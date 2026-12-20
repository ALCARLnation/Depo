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
    expect(first.viewer.email_address).to eq("viewer@demo-civil.local")
    expect(first.viewer.role).to eq("viewer")

    as_tenant(first.tenant) do
      expect(first.revision.bid_items.count).to be > 0
      expect(first.revision.bid_summary).to be_present
      expect(first.summary.strategy_notes).to include("curb alternate")
      expect(first.summary.unbalance_rationale).to include("Front-load")
      expect(first.revision.bid_summary.reload.proposal_inclusions).to be_present
      sold_item = first.revision.bid_items.where(item_type: "direct").detect { |i| i.sold_unit_price.present? }
      expect(sold_item).to be_present
      expect(first.revision.bid_summary.unbalanced_adjustments.to_d).to be > 0
      expect(first.workspace_profile.settings["hotkeys"]["ctrl+d"]).to eq("duplicate")
      expect(first.company_workspace_profile.scope).to eq("company")
      expect(first.company_workspace_profile.settings["hidden_columns"]).to include("standby_rate")
      expect(first.division_workspace_profile.scope).to eq("division")
      expect(first.division_workspace_profile.division_key).to eq(Seeds::DemoWorkspace::DEMO_DIVISION_KEY)
      expect(first.division_workspace_profile.settings["conditional_highlights"].first["threshold"]).to eq("10")
      grid = Bids::GridSerializer.call(first.revision, user: first.estimator, tenant: first.tenant)
      expect(grid[:hotkeys]["ctrl+d"]).to eq("duplicate")
      expect(grid[:hidden_columns]).to include("standby_rate")
      # Highlights live on the division layer — only appear when Resolver gets division_key.
      expect(grid[:conditional_highlights]).to eq([])
      resolved_hwy = WorkspaceProfiles::Resolver.call(
        tenant: first.tenant, user: first.estimator, division_key: Seeds::DemoWorkspace::DEMO_DIVISION_KEY
      )
      expect(resolved_hwy["settings"]["conditional_highlights"].first["threshold"]).to eq("10")
      expect(resolved_hwy["layers"].map { |l| l["scope"] }).to eq(%w[company division user])
      # Notes survive recalculate (cost-only update).
      first.revision.recalculate!
      expect(first.revision.bid_summary.reload.strategy_notes).to include("curb alternate")
      expect(first.revision.bid_summary.unbalance_rationale).to include("Front-load")
      expect(sold_item.reload.sold_unit_price).to be_present
      expect(first.prose_run.reload).to be_completed
      expect(first.prose_run.suggestions.first["applied_at"]).to be_present
      expect(first.similar_run.reload).to be_completed
      expect(first.similar_run.run_type).to eq("draft_from_similar")
      expect(first.similar_run.suggestions.any? { |s| s["code"] == "suggested_structure" }).to eq(true)
      expect(first.similar_run.suggestions.none? { |s| s["applied_at"].present? }).to eq(true)
      expect(first.outlier_run.reload).to be_completed
      expect(first.outlier_run.run_type).to eq("outlier_scan")
      expect(first.outlier_run.suggestions.any? { |s| s["code"].in?(%w[missing_mob missing_demob]) }).to eq(true)
      expect(first.outlier_run.suggestions.any? { |s| s["code"] == "zero_dollar_item" }).to eq(true)
      zero = first.revision.bid_items.find_by!(owner_item_no: Seeds::DemoWorkspace::ZERO_DOLLAR_ITEM_NO)
      expect(zero.direct_cost.to_d).to eq(0)
      expect(zero.activities).to be_present
      expect(first.outlier_run.suggestions.any? { |s| s["code"] == "expired_quote" }).to eq(true)
      expect(first.outlier_run.suggestions.any? { |s| s["code"] == "extreme_unbalanced" }).to eq(true)
      expect(first.outlier_run.suggestions.none? { |s| s["applied_at"].present? }).to eq(true)
      expect(first.quote_parse_run.reload).to be_completed
      expect(first.quote_parse_run.run_type).to eq("quote_parse")
      qp = first.quote_parse_run.suggestions.detect { |s| s["code"] == "kit_change_proposal_opened" }
      expect(qp).to be_present
      quote_parse_proposal = KitChangeProposal.find(qp["kit_change_proposal_id"])
      expect(quote_parse_proposal).to be_open
      expect(quote_parse_proposal.diff_set.size).to be >= 2
      expect(quote_parse_proposal.diff_set.map { |op| op["code"] }).to include("DZ-01", "TRK-01")
      expect(first.open_proposal).to be_open
      expect(first.open_proposal.id).not_to eq(quote_parse_proposal.id)
      head = KitRevision.unscoped_for_tenant(first.tenant).published.order(version: :desc).first
      expect(head.id).not_to eq(first.open_proposal.base_kit_revision_id)
      expect(first.quote.status).to eq("received")
      expect(first.quote.vendor_name).to eq("Rocky Mountain Haul LLC")
      expect(first.quote.amount.to_d).to eq(BigDecimal("78500.00"))
      expect(first.quote.scope_links.first["bid_item_id"]).to be_present
      expect(first.low_quote.status).to eq("received")
      expect(first.low_quote.vendor_name).to eq("Peak Range Trucking Co")
      expect(first.low_quote.amount.to_d).to eq(BigDecimal("72000.00"))
      expect(first.low_quote.amount.to_d).to be < first.quote.amount.to_d
      expect(first.quote_package.quotes.count).to eq(2)
      expect(first.quote.pdf_attachment).to be_attached
      expect(first.low_quote.pdf_attachment).to be_attached
      expect(first.low_quote).to be_expired
      expect(first.quote).not_to be_expired
      expect(first.quote.valid_until).to be > Date.current
    end

    bid_count = Bid.unscoped_for_tenant(first.tenant).count
    open_count = KitChangeProposal.unscoped_for_tenant(first.tenant).where(status: "open").count
    assist_count = EstimateAssistRun.unscoped_for_tenant(first.tenant).where(run_type: "proposal_prose").count
    similar_count = EstimateAssistRun.unscoped_for_tenant(first.tenant).where(run_type: "draft_from_similar").count
    outlier_count = EstimateAssistRun.unscoped_for_tenant(first.tenant).where(run_type: "outlier_scan").count
    quote_parse_count = EstimateAssistRun.unscoped_for_tenant(first.tenant).where(run_type: "quote_parse").count
    quote_count = Quote.unscoped_for_tenant(first.tenant).count

    second = described_class.call!(io: StringIO.new)
    expect(Bid.unscoped_for_tenant(second.tenant).count).to eq(bid_count)
    expect(KitChangeProposal.unscoped_for_tenant(second.tenant).where(status: "open").count).to eq(open_count)
    expect(EstimateAssistRun.unscoped_for_tenant(second.tenant).where(run_type: "proposal_prose").count).to eq(assist_count)
    expect(EstimateAssistRun.unscoped_for_tenant(second.tenant).where(run_type: "draft_from_similar").count).to eq(similar_count)
    expect(EstimateAssistRun.unscoped_for_tenant(second.tenant).where(run_type: "outlier_scan").count).to eq(outlier_count)
    expect(EstimateAssistRun.unscoped_for_tenant(second.tenant).where(run_type: "quote_parse").count).to eq(quote_parse_count)
    expect(Quote.unscoped_for_tenant(second.tenant).count).to eq(quote_count)
    expect(second.bid.id).to eq(first.bid.id)
    expect(second.prose_run.id).to eq(first.prose_run.id)
    expect(second.similar_run.id).to eq(first.similar_run.id)
    expect(second.outlier_run.id).to eq(first.outlier_run.id)
    expect(second.quote_parse_run.id).to eq(first.quote_parse_run.id)
    expect(second.low_quote.id).to eq(first.low_quote.id)
    expect(second.summary.id).to eq(first.summary.id)
    expect(second.summary.strategy_notes).to eq(first.summary.strategy_notes)
    expect(second.workspace_profile.id).to eq(first.workspace_profile.id)
    expect(second.company_workspace_profile.id).to eq(first.company_workspace_profile.id)
    expect(second.division_workspace_profile.id).to eq(first.division_workspace_profile.id)
    expect(io.string).to include("admin@demo-civil.local")
    expect(io.string).to include("viewer@demo-civil.local")
    expect(io.string).to include("DemoPass123!")
    expect(io.string).to include("Generate Proposal prefills")
    expect(second.viewer.id).to eq(first.viewer.id)
    expect(io.string).to include("decision_reason")
    expect(io.string).to include("Apply structure ready")
    expect(io.string).to include("Apply mob/demob ready")
    expect(io.string).to include("assist_quote_parse")
    expect(io.string).to include("multi-op KitChangeProposal")
    expect(io.string).to include("strategy_notes")
    expect(io.string).to include("ctrl+d")
  end
end
