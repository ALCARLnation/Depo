# frozen_string_literal: true

require "rails_helper"

RSpec.describe EstimateInput do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { KitRevision.create!(version: 1, status: "published") }
  let(:revision) { Bids::Creator.call!(tenant: tenant, name: "Fictional water main", kit_revision: kit).bid_revisions.first }

  before { Current.tenant = tenant }

  it "accepts only whole positive bigint identifiers" do
    [ nil, "0", "-1", "2extra", "1_2", " 2", [ 1 ], 2**63 ].each do |id|
      expect { described_class.id(id) }.to raise_error(ArgumentError)
    end
    expect(described_class.id("123")).to eq(123)
  end

  it "rejects malformed, nonfinite and out-of-scale inputs before casting" do
    [ nil, "", "-1", "NaN", "Infinity", "1e6", "1_000", "1.00001", "100000000000000", 1.25 ].each do |value|
      expect { described_class.decimal(:rate, value) }.to raise_error(ArgumentError)
    end
    expect(described_class.decimal(:rate, "99999999999999.9999")).to eq(BigDecimal("99999999999999.9999"))
    expect(Resource.new(base_rate: "20abc").tap(&:valid?).errors[:base]).to be_present
    expect(Quote.new(amount: "1.999").tap(&:valid?).errors[:base]).to be_present
    expect { revision.update!(markup_pct: "0.1abc") }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "rolls back the whole CSV on missing, zero, or duplicate quantities and identifiers" do
    {
      "2,Pipe,,LF" => ArgumentError,
      "2,Pipe,0,LF" => ArgumentError,
      "1,Pipe,2,LF" => ActiveRecord::RecordInvalid
    }.each do |bad, error|
      io = StringIO.new("owner_item_no,description,qty,unit\n1,Pipe,2,LF\n#{bad}\n")
      expect { Bids::CsvImporter.call!(bid_revision: revision, io: io) }.to raise_error(error)
      expect(revision.bid_items.reload).to be_empty
    end
  end

  it "rolls back an earlier grid edit on invalid quantity, scale, or id" do
    item = revision.bid_items.create!(owner_item_no: "W1", description: "Water", qty: "10", unit: "LF")
    patch = { "kind" => "bid_item", "id" => item.id, "field" => "qty", "value" => "20" }
    [ { "value" => "-1" }, { "value" => "0" }, { "value" => "2.00001" }, { "id" => "#{item.id}x" } ].each do |bad|
      expect { Bids::BatchPatch.call!(bid_revision: revision, patches: [ patch, patch.merge(bad) ]) }.to raise_error(ArgumentError)
      expect(item.reload.qty).to eq(BigDecimal("10"))
    end
  end

  it "never maps malformed approval indices to operation zero or publishes an empty selection" do
    proposal = KitChangeProposal.create!(base_kit_revision: kit, author_user: admin, author_type: "user",
      title: "Pipe price", rationale: "Vendor quote", diff_set: [ { op: "update_resource_rate", code: "P", base_rate: "2" } ])
    [ [ "oops" ], [] ].each do |indices|
      expect { proposal.approve!(by: admin, op_indices: indices) }.to raise_error(ArgumentError)
      expect(proposal.reload).to be_open
    end
    expect(KitRevision.count).to eq(1)
  end

  it "retains one failure audit while discarding partial analyzer writes" do
    run = EstimateAssistRun.create!(bid_revision: revision, requested_by: admin, run_type: "outlier_scan")
    allow(EstimateAssist::Runner).to receive(:execute) do
      AuditEvent.record!(action: "partial")
      raise ArgumentError, "invalid input"
    end
    expect { EstimateAssistRunJob.perform_now(run.id, tenant_id: tenant.id) }.to raise_error(ArgumentError, "invalid input")
    expect(run.reload).to be_failed
    expect(AuditEvent.where(action: "partial")).to be_empty
    expect(AuditEvent.where(action: "estimate_assist_run.failed").count).to eq(1)
  end
end
