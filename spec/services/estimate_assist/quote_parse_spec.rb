# frozen_string_literal: true

require "rails_helper"

RSpec.describe EstimateAssist::QuoteParse do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin", name: "Admin") }
  let(:estimator) { create_user!(tenant: tenant, role: "estimator", name: "Est") }
  let(:kit) do
    as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) }
  end
  let(:bid) do
    as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Quote Parse Bid", kit_revision: kit) }
  end
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "opens a multi-op KitChangeProposal from a CSV rate sheet" do
    as_tenant(tenant) do
      csv = <<~CSV
        code,operating_rate
        DZ-01,72.0000
        TRK-01,48.0000
      CSV

      suggestions = described_class.call(
        revision,
        input: { csv: csv, title: "Test rate sheet", rationale: "spec" },
        requested_by: estimator
      )

      expect(suggestions.size).to eq(1)
      suggestion = suggestions.first
      expect(suggestion["code"]).to eq("kit_change_proposal_opened")
      expect(suggestion["ops_count"]).to eq(2)

      proposal = KitChangeProposal.find(suggestion["kit_change_proposal_id"])
      expect(proposal).to be_open
      expect(proposal.author_type).to eq("ai_agent")
      expect(proposal.title).to eq("Test rate sheet")
      codes = proposal.diff_set.map { |op| op["code"] }
      expect(codes).to contain_exactly("DZ-01", "TRK-01")
      expect(proposal.diff_set.map { |op| op["op"] }.uniq).to eq([ "update_resource_rate" ])
    end
  end

  it "raises when CSV matches no kit resources" do
    as_tenant(tenant) do
      expect {
        described_class.call(
          revision,
          input: { csv: "code,operating_rate\nNOPE-99,1.0000\n" },
          requested_by: estimator
        )
      }.to raise_error(ArgumentError, /no matching resources/)
    end
  end
end
