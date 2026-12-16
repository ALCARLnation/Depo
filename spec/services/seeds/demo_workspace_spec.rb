# frozen_string_literal: true

require "rails_helper"
require "stringio"

RSpec.describe Seeds::DemoWorkspace do
  it "seeds idempotently without duplicating bids or open proposals" do
    io = StringIO.new
    first = described_class.call!(io: io)
    expect(first.tenant.slug).to eq("demo-civil")
    expect(first.admin.email_address).to eq("admin@demo-civil.local")
    expect(first.estimator.role).to eq("estimator")

    as_tenant(first.tenant) do
      expect(first.revision.bid_items.count).to be > 0
      expect(first.revision.bid_summary).to be_present
      expect(first.revision.bid_summary.reload.proposal_inclusions).to be_present
      expect(first.prose_run.reload).to be_completed
      expect(first.prose_run.suggestions.first["applied_at"]).to be_present
      expect(first.open_proposal).to be_open
      expect(first.quote.status).to eq("received")
      expect(first.quote.scope_links.first["bid_item_id"]).to be_present
    end

    bid_count = Bid.unscoped_for_tenant(first.tenant).count
    open_count = KitChangeProposal.unscoped_for_tenant(first.tenant).where(status: "open").count
    assist_count = EstimateAssistRun.unscoped_for_tenant(first.tenant).where(run_type: "proposal_prose").count

    second = described_class.call!(io: StringIO.new)
    expect(Bid.unscoped_for_tenant(second.tenant).count).to eq(bid_count)
    expect(KitChangeProposal.unscoped_for_tenant(second.tenant).where(status: "open").count).to eq(open_count)
    expect(EstimateAssistRun.unscoped_for_tenant(second.tenant).where(run_type: "proposal_prose").count).to eq(assist_count)
    expect(second.bid.id).to eq(first.bid.id)
    expect(second.prose_run.id).to eq(first.prose_run.id)
    expect(io.string).to include("admin@demo-civil.local")
    expect(io.string).to include("DemoPass123!")
    expect(io.string).to include("Generate Proposal prefills")
  end
end

