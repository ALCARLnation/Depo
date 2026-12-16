# frozen_string_literal: true

require "rails_helper"

RSpec.describe Demo::WalkthroughHub do
  describe ".steps_for" do
    it "returns empty when tenant is not demo-civil" do
      tenant = create_tenant!(slug: "other-co")
      expect(described_class.steps_for(tenant: tenant)).to eq([])
    end

    it "returns empty when demo-civil has no golden bid yet" do
      # db:prepare may already seed demo-civil (db/seeds.rb); do not require a fresh create.
      tenant = Tenant.find_by(slug: Seeds::DemoWorkspace::TENANT_SLUG) ||
        create_tenant!(slug: Seeds::DemoWorkspace::TENANT_SLUG, name: "Empty Demo")
      expect(
        Bid.unscoped_for_tenant(tenant).exists?(project_code: Demo::WalkthroughHub::GOLDEN_PROJECT_CODE)
      ).to eq(false)
      expect(described_class.steps_for(tenant: tenant)).to eq([])
    end

    it "builds DEMO walkthrough deep-links after demo seed" do
      result = Seeds::DemoWorkspace.call!(io: StringIO.new)
      admin_steps = described_class.steps_for(tenant: result.tenant, user: result.admin)
      estimator_steps = described_class.steps_for(tenant: result.tenant, user: result.estimator)

      numbers = admin_steps.map(&:number)
      expect(numbers).to include("0", "0b", "1", "2", "2b", "3", "4", "5", "6", "7")

      grid = admin_steps.detect { |s| s.number == "0b" }
      expect(grid.path).to eq(Rails.application.routes.url_helpers.bid_bid_revision_path(result.bid, result.revision))

      diffset = admin_steps.detect { |s| s.number == "2" }
      expect(diffset.path).to eq(
        Rails.application.routes.url_helpers.kit_change_proposal_path(result.open_proposal)
      )

      partial = admin_steps.detect { |s| s.number == "2b" }
      quote_parse_proposal = KitChangeProposal.unscoped_for_tenant(result.tenant)
        .find_by!(title: Seeds::DemoWorkspace::QUOTE_PARSE_PROPOSAL_TITLE)
      expect(partial.path).to eq(
        Rails.application.routes.url_helpers.kit_change_proposal_path(quote_parse_proposal)
      )
      expect(partial.path).not_to eq(diffset.path)

      assist = admin_steps.detect { |s| s.number == "3" }
      expect(assist.path).to eq(
        Rails.application.routes.url_helpers.bid_bid_revision_estimate_assist_runs_path(result.bid, result.revision)
      )

      expect(admin_steps.detect { |s| s.number == "6" }).to be_present
      expect(estimator_steps.detect { |s| s.number == "6" }).to be_nil
    end
  end
end
