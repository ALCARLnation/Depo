# frozen_string_literal: true

module Demo
  # Resolves DEMO.md walkthrough deep-links for the demo-civil tenant dashboard.
  # Returns [] when the tenant is not demo or the golden bid has not been seeded.
  class WalkthroughHub
    include Rails.application.routes.url_helpers

    GOLDEN_PROJECT_CODE = "mass_earthwork_haul_spread"

    Step = Struct.new(:number, :title, :hint, :path, :badge, keyword_init: true)

    def self.steps_for(tenant:, user: nil)
      new(tenant: tenant, user: user).steps
    end

    def initialize(tenant:, user: nil)
      @tenant = tenant
      @user = user
    end

    def steps
      return [] unless demo_tenant?
      return [] if bid.nil? || revision.nil?

      [
        workspace_step,
        grid_step,
        kit_upgrade_step,
        diffset_rebase_step,
        diffset_partial_step,
        assist_step,
        *assist_run_steps,
        quotes_step,
        summary_step,
        audit_step,
        viewer_step
      ].compact
    end

    private

    attr_reader :tenant, :user

    def demo_tenant?
      tenant.slug == Seeds::DemoWorkspace::TENANT_SLUG
    end

    def bid
      @bid ||= Bid.unscoped_for_tenant(tenant).find_by(project_code: GOLDEN_PROJECT_CODE)
    end

    def revision
      return @revision if defined?(@revision)

      @revision = if bid
        BidRevision.unscoped_for_tenant(tenant)
          .where(bid_id: bid.id)
          .order(revision_number: :desc)
          .first
      end
    end

    def open_proposal
      @open_proposal ||= KitChangeProposal.unscoped_for_tenant(tenant)
        .where(status: "open", title: Seeds::DemoWorkspace::OPEN_PROPOSAL_TITLE)
        .order(:id).first
    end

    def quote_parse_proposal
      @quote_parse_proposal ||= KitChangeProposal.unscoped_for_tenant(tenant)
        .where(status: "open", title: Seeds::DemoWorkspace::QUOTE_PARSE_PROPOSAL_TITLE)
        .order(:id).first
    end

    def kit_upgrade_offer
      @kit_upgrade_offer ||= KitUpgradeOffer.unscoped_for_tenant(tenant)
        .where(bid_revision_id: revision.id, status: "pending")
        .order(:id).first
    end

    def quote_package
      @quote_package ||= QuotePackage.unscoped_for_tenant(tenant)
        .where(bid_revision_id: revision.id, name: Seeds::DemoWorkspace::QUOTE_PACKAGE_NAME)
        .order(:id).first
    end

    def assist_index_path
      bid_bid_revision_estimate_assist_runs_path(bid, revision)
    end

    def workspace_step
      Step.new(
        number: "0",
        title: "Workspace prefs",
        hint: "Company hides standby; user Ctrl+D; ?division_key=highway adds prod highlights.",
        path: workspace_profile_path,
        badge: nil
      )
    end

    def grid_step
      Step.new(
        number: "0b",
        title: "Bid grid",
        hint: "Sold $/u, Duration hrs, Util / Waste %, Use standby, sample BidItems CSV, DEMO-Z$ zero-dollar row.",
        path: bid_bid_revision_path(bid, revision),
        badge: nil
      )
    end

    def kit_upgrade_step
      return nil unless kit_upgrade_offer

      Step.new(
        number: "1",
        title: "Kit upgrade offer",
        hint: "Review Δ vs published HEAD → Accept or Decline.",
        path: kit_upgrade_offer_path(kit_upgrade_offer),
        badge: "admin"
      )
    end

    def diffset_rebase_step
      return nil unless open_proposal

      Step.new(
        number: "2",
        title: "DiffSet — EX-336 rebase",
        hint: "Amber rebase banner (HEAD moved) → side-by-side Before/After → Approve / Reject / Revert.",
        path: kit_change_proposal_path(open_proposal),
        badge: nil
      )
    end

    def diffset_partial_step
      return nil unless quote_parse_proposal

      Step.new(
        number: "2b",
        title: "DiffSet — quote parse multi-op",
        hint: "DZ-01 + TRK-01 → uncheck one op → Approve selected (partial approve).",
        path: kit_change_proposal_path(quote_parse_proposal),
        badge: nil
      )
    end

    def assist_step
      Step.new(
        number: "3",
        title: "Assist runs",
        hint: "All Assist runs and live run forms.",
        path: assist_index_path,
        badge: nil
      )
    end

    def assist_run_steps
      runs = EstimateAssistRun.unscoped_for_tenant(tenant)
        .where(bid_revision_id: revision.id, status: "completed")
        .order(id: :desc).group_by(&:run_type)

      [
        [ "3a", "draft_from_similar", "suggested_structure", "Assist — Draft from similar", "Review suggested activities and apply structure when ready." ],
        [ "3b", "outlier_scan", "zero_dollar_item", "Assist — Outlier scan", "Review risk suggestions; open the zero-dollar item in the grid." ],
        [ "3c", "quote_parse", "kit_change_proposal_opened", "Assist — Quote parse", "Review rate-sheet suggestions and the linked KitChangeProposal." ],
        [ "3d", "proposal_prose", "prose_draft", "Assist — Proposal prose", "Review inclusions, exclusions and clarifications for Generate Proposal." ]
      ].filter_map do |number, run_type, code, title, hint|
        run = Array(runs[run_type]).find do |candidate|
          Array(candidate.suggestions).any? { |suggestion| suggestion["code"] == code }
        end
        next unless run

        Step.new(number: number, title: title, hint: hint, path: estimate_assist_run_path(run), badge: nil)
      end
    end

    def quotes_step
      return nil unless quote_package

      Step.new(
        number: "4",
        title: "Quote package",
        hint: "Stub PDFs → award Rocky Mountain with decision reason (or one-click low).",
        path: bid_bid_revision_quote_package_path(bid, revision, quote_package),
        badge: nil
      )
    end

    def summary_step
      Step.new(
        number: "5",
        title: "Summary & freeze",
        hint: "Spread allocations → freeze → Export winning budget CSV / JSON → proposal PDF.",
        path: summary_bid_bid_revision_path(bid, revision),
        badge: nil
      )
    end

    def audit_step
      return nil unless user&.admin?

      Step.new(
        number: "6",
        title: "Audit trail",
        hint: "Filter freezes / DiffSet approvals / JSON exports.",
        path: audit_events_path,
        badge: "admin"
      )
    end

    def viewer_step
      Step.new(
        number: "7",
        title: "Executive viewer",
        hint: "Sign in as viewer@demo-civil.local — bids list totals/margins; writes blocked.",
        path: bids_path,
        badge: "viewer"
      )
    end
  end
end
