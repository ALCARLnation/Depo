# frozen_string_literal: true

module Seeds
  # Idempotent demo tenant for local walkthroughs. Does not alter Calc::Engine or golden fixtures.
  class DemoWorkspace
    TENANT_SLUG = "demo-civil"
    TENANT_NAME = "Front Range Heavy Civil"
    ADMIN_EMAIL = "admin@demo-civil.local"
    ESTIMATOR_EMAIL = "estimator@demo-civil.local"
    VIEWER_EMAIL = "viewer@demo-civil.local"
    PASSWORD = "DemoPass123!"
    GOLDEN_PATH = Rails.root.join("spec/fixtures/golden_estimates/mass_earthwork_haul_spread.yml")
    OPEN_PROPOSAL_TITLE = "Demo: EX-336 operating rate bump"
    HISTORY_PROPOSAL_TITLE = "Demo: EX-336 rate bump (approve+revert history)"
    HEAD_BUMP_TITLE = "Demo: EX-336 published HEAD bump (for kit upgrade)"
    REBASE_BUMP_TITLE = "Demo: DZ-01 published HEAD bump (DiffSet rebase warning)"
    QUOTE_PARSE_PROPOSAL_TITLE = "Demo: AI rate sheet parse (DZ-01 + TRK-01)"
    QUOTE_PACKAGE_NAME = "Demo Haul Subquotes"
    DEMO_RATE_SHEET_PATH = Rails.root.join("spec/fixtures/files/demo_rate_sheet.csv")
    DEMO_STRATEGY_NOTES = <<~TEXT.strip
      Win with curb alternate + competitive haul package.
      Prefer Rocky Mountain Haul despite higher price (bonding + traffic control covered).
      Keep production close to kit defaults; flag outliers before freeze.
    TEXT
    DEMO_UNBALANCE_RATIONALE = <<~TEXT.strip
      Front-load mobilization / early earthwork pay items to improve cash flow;
      stay within owner unbalanced-bid thresholds documented in addendum A.
    TEXT
    DEMO_HOTKEYS = { "ctrl+d" => "duplicate" }.freeze
    DEMO_HIDDEN_COLUMNS = [ "standby_rate" ].freeze
    DEMO_DIVISION_KEY = "highway".freeze
    DEMO_DIVISION_HIGHLIGHTS = [
      { "field" => "production_rate", "op" => "pct_off_kit", "threshold" => "10" }
    ].freeze
    ZERO_DOLLAR_ITEM_NO = "DEMO-Z$".freeze
    ZERO_DOLLAR_DESCRIPTION = "Placeholder scope (zero-dollar Assist demo)".freeze

    Result = Struct.new(
      :tenant, :admin, :estimator, :viewer, :kit, :bid, :revision, :open_proposal, :quote_package, :quote, :low_quote,
      :kit_upgrade_offer, :prose_run, :similar_run, :outlier_run, :quote_parse_run, :summary,
      :workspace_profile, :company_workspace_profile, :division_workspace_profile,
      keyword_init: true
    )

    def self.call!(io: $stdout)
      new(io).call!
    end

    def initialize(io)
      @io = io
    end

    def call!
      Current.reset
      tenant = find_or_create_tenant!
      Current.tenant = tenant

      admin = find_or_create_user!(tenant, ADMIN_EMAIL, "Demo Owner", "owner")
      estimator = find_or_create_user!(tenant, ESTIMATOR_EMAIL, "Demo Estimator", "estimator")
      viewer = find_or_create_user!(tenant, VIEWER_EMAIL, "Demo Executive", "viewer")

      kit = ensure_published_kit!(tenant, admin)
      company_workspace = ensure_company_workspace_prefs!(tenant)
      division_workspace = ensure_division_workspace_prefs!(tenant)
      workspace_profile = ensure_estimator_workspace_prefs!(tenant, estimator)
      ensure_past_similar_bid!(tenant, kit)
      bid, revision = ensure_golden_bid!(tenant, kit)
      retag_pinned_kit_lineage!(revision, kit)
      ensure_history_proposal!(tenant, admin, kit)
      # Open EX-336 DiffSet before kit-upgrade HEAD bump so base lags published HEAD (rebase banner).
      open_proposal = ensure_open_proposal!(tenant, estimator, kit)
      ensure_head_rate_bump!(tenant, admin)
      # Legacy seeds opened EX-336 after the bump — publish a non-EX-336 HEAD bump so banner demos.
      ensure_open_proposal_behind_head!(tenant, admin, open_proposal)
      package, quote, low_quote = ensure_quote_package!(tenant, revision)
      upgrade_offer = ensure_kit_upgrade_offer!(revision, admin)
      prose_run = ensure_assist_prose_applied!(revision, estimator)
      similar_run = ensure_assist_similar_run!(revision, estimator)
      summary = ensure_summary_notes!(revision)
      # Sold override before outlier seed so extreme_unbalanced is present on the Assist run.
      ensure_sold_unit_price_demo!(revision)
      # $0 direct + activity before outlier seed so zero_dollar_item Open-in-grid is demoable.
      ensure_zero_dollar_demo_item!(revision)
      outlier_run = ensure_assist_outlier_run!(revision, estimator)
      quote_parse_run = ensure_assist_quote_parse_run!(revision, estimator)

      print_credentials!(
        tenant, admin, estimator, viewer, bid, revision, open_proposal, package, upgrade_offer,
        prose_run, similar_run, outlier_run, quote_parse_run
      )

      Result.new(
        tenant: tenant,
        admin: admin,
        estimator: estimator,
        viewer: viewer,
        kit: kit,
        bid: bid,
        revision: revision,
        open_proposal: open_proposal,
        quote_package: package,
        quote: quote,
        low_quote: low_quote,
        kit_upgrade_offer: upgrade_offer,
        prose_run: prose_run,
        similar_run: similar_run,
        outlier_run: outlier_run,
        quote_parse_run: quote_parse_run,
        summary: summary,
        workspace_profile: workspace_profile,
        company_workspace_profile: company_workspace,
        division_workspace_profile: division_workspace
      )
    ensure
      Current.reset
    end

    private

    # Company layer: hide standby for everyone (user/division leave this key blank so company shows).
    def ensure_company_workspace_prefs!(tenant)
      profile = WorkspaceProfile.unscoped_for_tenant(tenant).find_or_initialize_by(
        scope: "company",
        division_key: nil,
        user_id: nil
      )
      settings = (profile.settings || {}).deep_stringify_keys
      changed = false
      if Array(settings["hidden_columns"]).blank?
        settings["hidden_columns"] = DEMO_HIDDEN_COLUMNS
        changed = true
      end
      if changed || profile.new_record?
        profile.tenant = tenant
        profile.settings = settings
        profile.save!
        @io.puts "Seeded company WorkspaceProfile (hide standby_rate)."
      end
      profile.reload
    end

    # Division layer (highway): prod highlights >10% off kit — visible with ?division_key=highway.
    def ensure_division_workspace_prefs!(tenant)
      profile = WorkspaceProfile.unscoped_for_tenant(tenant).find_or_initialize_by(
        scope: "division",
        division_key: DEMO_DIVISION_KEY,
        user_id: nil
      )
      settings = (profile.settings || {}).deep_stringify_keys
      changed = false
      if Array(settings["conditional_highlights"]).blank?
        settings["conditional_highlights"] = DEMO_DIVISION_HIGHLIGHTS
        changed = true
      end
      if changed || profile.new_record?
        profile.tenant = tenant
        profile.settings = settings
        profile.save!
        @io.puts "Seeded division WorkspaceProfile '#{DEMO_DIVISION_KEY}' (prod >10% off kit)."
      end
      profile.reload
    end

    # Estimator user layer: Ctrl+D → duplicate only (company owns hide-standby; division owns highlights).
    # Idempotent: fills blank keys only (estimator edits survive re-seed).
    def ensure_estimator_workspace_prefs!(tenant, estimator)
      profile = WorkspaceProfile.unscoped_for_tenant(tenant).find_or_initialize_by(
        scope: "user",
        user_id: estimator.id
      )
      settings = (profile.settings || {}).deep_stringify_keys
      changed = false

      hotkeys = settings["hotkeys"].is_a?(Hash) ? settings["hotkeys"].stringify_keys : {}
      if hotkeys["ctrl+d"].blank?
        settings["hotkeys"] = hotkeys.merge(DEMO_HOTKEYS)
        changed = true
      end

      if changed || profile.new_record?
        profile.tenant = tenant
        profile.settings = settings
        profile.save!
        @io.puts "Seeded estimator WorkspaceProfile (ctrl+d → duplicate)."
      end
      profile.reload
    end

    def find_or_create_tenant!
      tenant = Tenant.find_or_initialize_by(slug: TENANT_SLUG)
      tenant.name = TENANT_NAME
      tenant.agent_connector_enabled = false if tenant.new_record?
      tenant.save!
      tenant
    end

    def find_or_create_user!(tenant, email, name, role)
      user = User.unscoped.find_or_initialize_by(tenant_id: tenant.id, email_address: email)
      user.assign_attributes(
        name: name,
        role: role,
        password: PASSWORD,
        password_confirmation: PASSWORD
      )
      user.save!
      user
    end

    def ensure_published_kit!(tenant, publisher)
      existing = KitRevision.unscoped_for_tenant(tenant).published.order(version: :desc).first
      return existing if existing

      @io.puts "Seeding Default Civil Kit…"
      Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: publisher)
    end

    # Compact prior job so draft_from_similar has tenant history to propose from.
    def ensure_past_similar_bid!(tenant, kit)
      past = Bid.unscoped_for_tenant(tenant).find_by(project_code: "demo-past-mass-ex")
      return past if past

      @io.puts "Seeding past similar bid for Assist apply demos…"
      pin = KitRevision.unscoped_for_tenant(tenant).published.order(version: :asc).first || kit
      bid = Bids::Creator.call!(
        tenant: tenant,
        name: "I-70 Frontage Mass Excavate (prior)",
        project_code: "demo-past-mass-ex",
        kit_revision: pin
      )
      revision = bid.bid_revisions.first
      item = revision.bid_items.create!(
        tenant: tenant,
        owner_item_no: "100",
        description: "Mass excavate and haul",
        qty: "12000",
        unit: "CY",
        item_type: "direct",
        position: 0
      )
      assembly = pin.assemblies.find_by(code: "ASM-MASS-EX")
      Bids::AssemblyInserter.call!(bid_revision: revision, bid_item: item, assembly: assembly) if assembly
      bid.update!(status: "awarded")
      bid
    end

    def ensure_golden_bid!(tenant, kit)
      data = YAML.load_file(GOLDEN_PATH)
      project_code = data.fetch("id")
      bid = Bid.unscoped_for_tenant(tenant).find_by(project_code: project_code)

      if bid.nil?
        @io.puts "Importing golden estimate #{project_code}…"
        revision = GoldenEstimates::Importer.import!(GOLDEN_PATH, tenant: tenant)
        bid = revision.bid
        revision.update!(kit_revision: kit) if revision.kit_revision_id.blank?
        revision.recalculate!
      else
        revision = bid.bid_revisions.order(revision_number: :desc).first
        revision.update!(kit_revision: kit) if revision.kit_revision_id.blank? && kit
        if revision.draft? && !revision.frozen?
          revision.recalculate!
        end
      end

      [ bid, revision.reload ]
    end

    # Golden importer tags rates as bid_override; retag codes that exist in the kit so
    # Offer Kit Upgrade rematerializes them from published HEAD (overrides stay put).
    def retag_pinned_kit_lineage!(revision, kit)
      codes = kit.resources.pluck(:code)
      scope = ActivityResource.unscoped_for_tenant(revision.tenant)
        .joins(activity: :bid_item)
        .where(bid_items: { bid_revision_id: revision.id })
        .where(resource_code: codes)
        .where.not(rate_source_lineage: "activity_override")
      updated = scope.update_all(rate_source_lineage: "pinned_kit")
      @io.puts "Tagged #{updated} activity resources as pinned_kit for upgrade demos." if updated.positive?
    end

    def ensure_head_rate_bump!(tenant, admin)
      existing = KitChangeProposal.unscoped_for_tenant(tenant).find_by(title: HEAD_BUMP_TITLE)
      return existing if existing

      head = KitRevision.unscoped_for_tenant(tenant).published.order(version: :desc).first
      resource = head.resources.find_by!(code: "EX-336")
      proposal = KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: head,
        author_type: "user",
        author_user: admin,
        title: HEAD_BUMP_TITLE,
        rationale: "Demo seed: publish a lasting EX-336 bump so Offer Kit Upgrade shows a non-zero delta.",
        evidence_refs: [ { "source" => "demo_seed", "note" => "kit_upgrade" } ],
        diff_set: [
          {
            "op" => "update_resource_rate",
            "code" => "EX-336",
            "operating_rate" => "175.0000",
            "before_operating_rate" => Bids::DecimalFormat.call(resource.operating_rate)
          }
        ]
      )
      proposal.approve!(by: admin)
      @io.puts "Published lasting kit HEAD bump '#{HEAD_BUMP_TITLE}'."
      proposal.reload
    end

    def ensure_kit_upgrade_offer!(revision, admin)
      pending = KitUpgradeOffer.unscoped_for_tenant(revision.tenant).pending.find_by(bid_revision_id: revision.id)
      return pending if pending

      head = KitRevision.unscoped_for_tenant(revision.tenant).published.order(version: :desc).first
      return nil if revision.kit_revision_id.blank? || head.nil? || head.id == revision.kit_revision_id

      Bids::KitUpgrade.offer!(bid_revision: revision, by: admin, to_kit: head)
    end

    def ensure_history_proposal!(tenant, admin, kit)
      history = KitChangeProposal.unscoped_for_tenant(tenant).find_by(title: HISTORY_PROPOSAL_TITLE)
      return history if history

      resource = kit.resources.find_by!(code: "EX-336")
      proposal = KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: kit,
        author_type: "user",
        author_user: admin,
        title: HISTORY_PROPOSAL_TITLE,
        rationale: "Demo seed: exercise approve then revert for DiffSet inverse ops.",
        evidence_refs: [ { "source" => "demo_seed" } ],
        diff_set: [
          {
            "op" => "update_resource_rate",
            "code" => "EX-336",
            "operating_rate" => "60.0000",
            "before_operating_rate" => Bids::DecimalFormat.call(resource.operating_rate)
          }
        ]
      )
      proposal.approve!(by: admin)
      proposal.revert!(by: admin)
      @io.puts "Ran DiffSet approve + revert on '#{HISTORY_PROPOSAL_TITLE}'."
      proposal.reload
    end

    def ensure_open_proposal!(tenant, author, kit)
      open = KitChangeProposal.unscoped_for_tenant(tenant)
        .where(status: "open", title: OPEN_PROPOSAL_TITLE).order(:id).first
      return open if open

      # Base on current published HEAD; caller publishes a later HEAD so rebase warning demos.
      head = KitRevision.unscoped_for_tenant(tenant).published.order(version: :desc).first
      resource = head.resources.find_by!(code: "EX-336")
      KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: head,
        author_type: "user",
        author_user: author,
        title: OPEN_PROPOSAL_TITLE,
        rationale: "Q3 invoice scan suggests excavator operating cost is understated for Front Range work.",
        evidence_refs: [ { "source" => "demo_seed", "note" => "open for DiffSet UI" } ],
        diff_set: [
          {
            "op" => "update_resource_rate",
            "code" => "EX-336",
            "operating_rate" => "192.5000",
            "before_operating_rate" => Bids::DecimalFormat.call(resource.operating_rate)
          }
        ]
      )
    end

    # When the open EX-336 proposal still matches published HEAD (legacy seed order), publish a
    # lasting DZ-01 bump so DiffSet show renders the amber rebase warning. Leaves EX-336 DiffSet intact.
    def ensure_open_proposal_behind_head!(tenant, admin, open_proposal)
      return nil if open_proposal.nil?

      head = KitRevision.unscoped_for_tenant(tenant).published.order(version: :desc).first
      return nil if head.nil?
      return nil if head.id != open_proposal.base_kit_revision_id

      existing = KitChangeProposal.unscoped_for_tenant(tenant).find_by(title: REBASE_BUMP_TITLE)
      return existing if existing

      resource = head.resources.find_by!(code: "DZ-01")
      proposal = KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: head,
        author_type: "user",
        author_user: admin,
        title: REBASE_BUMP_TITLE,
        rationale: "Demo seed: publish a lasting DZ-01 bump so open EX-336 DiffSet shows HEAD-moved rebase warning.",
        evidence_refs: [ { "source" => "demo_seed", "note" => "diffset_rebase" } ],
        diff_set: [
          {
            "op" => "update_resource_rate",
            "code" => "DZ-01",
            "operating_rate" => "62.0000",
            "before_operating_rate" => Bids::DecimalFormat.call(resource.operating_rate)
          }
        ]
      )
      proposal.approve!(by: admin)
      @io.puts "Published lasting kit HEAD bump '#{REBASE_BUMP_TITLE}' (open EX-336 now behind HEAD)."
      proposal.reload
    end

    # Direct BidItem with activity but $0 direct_cost so OutlierAuditor flags zero_dollar_item.
    # Position first (not last) so pro_rata_cost remainder stays on haul directs — no golden-total churn.
    # Idempotent by owner_item_no. Does not touch golden fixtures.
    def ensure_zero_dollar_demo_item!(revision)
      existing = revision.bid_items.find_by(owner_item_no: ZERO_DOLLAR_ITEM_NO)
      if existing
        if existing.direct? && existing.activities.any? && existing.direct_cost.to_d.zero?
          return existing
        end
      end

      item = existing || revision.bid_items.new(
        tenant: revision.tenant,
        owner_item_no: ZERO_DOLLAR_ITEM_NO
      )
      item.assign_attributes(
        description: ZERO_DOLLAR_DESCRIPTION,
        qty: "1.0000",
        unit: "LS",
        item_type: "direct",
        position: -1,
        direct_cost: "0"
      )
      item.save!
      if item.activities.none?
        item.activities.create!(
          tenant: revision.tenant,
          description: "Scope TBD — needs crew/structure",
          qty: "1.0000",
          unit: "LS",
          calc_mode: "fixed_hours",
          duration_hours: "0",
          position: 0
        )
      end
      # No resources → stays $0 after recalculate; first position avoids absorbing spread remainder.
      revision.recalculate! unless revision.frozen?
      item.reload
      raise "demo zero-dollar item still has cost" unless item.direct_cost.to_d.zero?

      @io.puts "Seeded zero-dollar BidItem #{ZERO_DOLLAR_ITEM_NO} (Assist zero_dollar_item Open-in-grid)."
      item
    end

    # Completed outlier_scan run (mob/demob + zero_dollar + expired_quote + extreme_unbalanced when applicable).
    # Do not apply onto golden revision.
    def ensure_assist_outlier_run!(revision, estimator)
      expired_needed = Quote.unscoped_for_tenant(revision.tenant)
        .where(bid_revision_id: revision.id)
        .expired
        .exists?
      unbalance_needed = revision.bid_items.any? { |i| EstimateAssist::OutlierAuditor.extreme_unbalance?(i) }
      zero_dollar_needed = revision.bid_items.any? { |i|
        i.direct? && i.direct_cost.to_d.zero? && i.activities.any?
      }

      existing = EstimateAssistRun.unscoped_for_tenant(revision.tenant)
        .where(bid_revision_id: revision.id, run_type: "outlier_scan", status: "completed")
        .order(:id)
        .detect { |run|
          outlier_seed_complete?(
            run,
            expired_needed: expired_needed,
            unbalance_needed: unbalance_needed,
            zero_dollar_needed: zero_dollar_needed
          )
        }
      return existing if existing

      run = EstimateAssistRun.create!(
        tenant: revision.tenant,
        bid_revision: revision,
        requested_by: estimator,
        run_type: "outlier_scan",
        input: {},
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id)
      run.reload
      raise "demo outlier_scan assist failed: #{run.error_message}" unless run.completed?
      unless outlier_seed_complete?(
        run,
        expired_needed: expired_needed,
        unbalance_needed: unbalance_needed,
        zero_dollar_needed: zero_dollar_needed
      )
        raise "demo outlier_scan missing expected suggestions " \
              "(mob/demob#{' + zero_dollar_item' if zero_dollar_needed}" \
              "#{' + expired_quote' if expired_needed}#{' + extreme_unbalanced' if unbalance_needed})"
      end

      @io.puts "Seeded completed Assist outlier_scan run ##{run.id} " \
               "(Apply mob/demob ready; zero_dollar / expired_quote / extreme_unbalanced when applicable; not applied)."
      run
    end

    def outlier_seed_complete?(run, expired_needed:, unbalance_needed:, zero_dollar_needed:)
      codes = Array(run.suggestions).map { |s| s["code"] }
      return false unless codes.intersect?(%w[missing_mob missing_demob])
      return false if zero_dollar_needed && !codes.include?("zero_dollar_item")
      return false if expired_needed && !codes.include?("expired_quote")
      return false if unbalance_needed && !codes.include?("extreme_unbalanced")

      true
    end

    # Completed quote_parse run → open multi-op KitChangeProposal (DZ-01 + TRK-01; leave open).
    # Prefer non-EX-336 codes so the single-op DiffSet demo proposal stays distinct.
    def ensure_assist_quote_parse_run!(revision, estimator)
      existing = EstimateAssistRun.unscoped_for_tenant(revision.tenant)
        .where(bid_revision_id: revision.id, run_type: "quote_parse", status: "completed")
        .order(:id)
        .detect { |run| quote_parse_seed_complete?(run) }
      return existing if existing

      raise "missing demo rate sheet fixture at #{DEMO_RATE_SHEET_PATH}" unless DEMO_RATE_SHEET_PATH.file?

      run = EstimateAssistRun.create!(
        tenant: revision.tenant,
        bid_revision: revision,
        requested_by: estimator,
        run_type: "quote_parse",
        input: {
          "csv" => File.read(DEMO_RATE_SHEET_PATH),
          "title" => QUOTE_PARSE_PROPOSAL_TITLE,
          "rationale" => "Demo seed: vendor rate sheet → multi-op KitChangeProposal for DiffSet review"
        },
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id)
      run.reload
      raise "demo quote_parse assist failed: #{run.error_message}" unless run.completed?
      raise "demo quote_parse missing kit_change_proposal_opened / multi-op proposal" unless quote_parse_seed_complete?(run)

      @io.puts "Seeded completed Assist quote_parse run ##{run.id} " \
               "(multi-op KitChangeProposal open for DiffSet review; not approved)."
      run
    end

    def quote_parse_seed_complete?(run)
      suggestion = Array(run.suggestions).detect { |s| s["code"] == "kit_change_proposal_opened" }
      return false if suggestion.nil?

      proposal_id = suggestion["kit_change_proposal_id"]
      return false if proposal_id.blank?

      proposal = KitChangeProposal.unscoped_for_tenant(run.tenant).find_by(id: proposal_id)
      return false if proposal.nil? || !proposal.open?

      ops = Array(proposal.diff_set)
      codes = ops.map { |op| op["code"] }
      codes.include?("DZ-01") && codes.include?("TRK-01") && ops.size >= 2
    end

    # Completed draft_from_similar run (suggestions only — do not apply onto golden revision).
    def ensure_assist_similar_run!(revision, estimator)
      existing = EstimateAssistRun.unscoped_for_tenant(revision.tenant)
        .where(bid_revision_id: revision.id, run_type: "draft_from_similar", status: "completed")
        .order(:id)
        .detect { |run| Array(run.suggestions).any? { |s| s["code"] == "suggested_structure" } }
      return existing if existing

      run = EstimateAssistRun.create!(
        tenant: revision.tenant,
        bid_revision: revision,
        requested_by: estimator,
        run_type: "draft_from_similar",
        input: { "query" => "Mass excavate" },
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id)
      run.reload
      raise "demo draft_from_similar assist failed: #{run.error_message}" unless run.completed?
      unless Array(run.suggestions).any? { |s| s["code"] == "suggested_structure" }
        raise "demo draft_from_similar produced no suggested_structure (past similar bid missing?)"
      end

      @io.puts "Seeded completed Assist draft_from_similar run ##{run.id} (Apply structure ready; not applied)."
      run
    end

    # One sold_unit_price override (~15% above balanced) so grid unbalance + extreme_unbalanced Assist fire.
    # Idempotent: skip if any direct item already has sold_unit_price (estimator edits survive re-seed).
    # Does not touch golden fixtures.
    def ensure_sold_unit_price_demo!(revision)
      revision.recalculate! if revision.bid_summary.nil?
      directs = revision.bid_items.where(item_type: "direct").order(:position, :id).to_a
      return nil if directs.any? { |i| i.sold_unit_price.present? }

      item = directs.detect { |i| i.balanced_unit_price.present? && i.qty.to_d.positive? }
      return nil if item.nil?

      sold = (item.balanced_unit_price.to_d * BigDecimal("1.15")).round(4)
      item.update!(sold_unit_price: sold)
      revision.recalculate!
      @io.puts "Seeded sold_unit_price override on BidItem ##{item.id} (~15% above balanced; unbalance demo)."
      item.reload
    end

    # Executive pins on BidSummary so summary walkthrough shows strategy/unbalance without typing.
    # Idempotent: fills blanks only (estimator edits survive re-seed). Survives recalculate.
    def ensure_summary_notes!(revision)
      revision.recalculate! if revision.bid_summary.nil?
      summary = revision.bid_summary || revision.create_bid_summary!(tenant: revision.tenant)
      attrs = {}
      attrs[:strategy_notes] = DEMO_STRATEGY_NOTES if summary.strategy_notes.blank?
      attrs[:unbalance_rationale] = DEMO_UNBALANCE_RATIONALE if summary.unbalance_rationale.blank?
      if attrs.any?
        summary.update!(attrs)
        @io.puts "Seeded BidSummary strategy_notes / unbalance_rationale for summary demos."
      end
      summary.reload
    end

    # Completed + applied proposal_prose run so Generate Proposal prefills in demos.
    def ensure_assist_prose_applied!(revision, estimator)
      existing = EstimateAssistRun.unscoped_for_tenant(revision.tenant)
        .where(bid_revision_id: revision.id, run_type: "proposal_prose", status: "completed")
        .order(:id)
        .detect { |run| Array(run.suggestions).any? { |s| s["applied_at"].present? } }
      return existing if existing

      revision.recalculate! if revision.bid_summary.nil?
      run = EstimateAssistRun.create!(
        tenant: revision.tenant,
        bid_revision: revision,
        requested_by: estimator,
        run_type: "proposal_prose",
        input: {},
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id)
      run.reload
      raise "demo proposal_prose assist failed: #{run.error_message}" unless run.completed?

      EstimateAssist::ApplyProse.call!(run: run, suggestion_index: 0, by: estimator)
      @io.puts "Applied Assist proposal prose onto bid summary (run ##{run.id})."
      run.reload
    end

    def ensure_quote_package!(tenant, revision)
      package = QuotePackage.unscoped_for_tenant(tenant)
        .find_or_create_by!(bid_revision: revision, name: QUOTE_PACKAGE_NAME) do |pkg|
          pkg.tenant = tenant
          pkg.scope_description = "Haul / trucking subcontract comparison for mass earthwork demo bid"
        end

      item = revision.bid_items.order(:position, :id).find { |i| i.direct? } || revision.bid_items.first
      scope_links = [
        {
          "bid_item_id" => item&.id,
          "owner_item_no" => item&.owner_item_no,
          "description" => item&.description
        }.compact
      ]

      # Higher received quote — award requires decision_reason once a lower sibling exists.
      quote = upsert_demo_quote!(
        tenant: tenant,
        revision: revision,
        package: package,
        vendor_name: "Rocky Mountain Haul LLC",
        amount: "78500.00",
        notes: "Preferred haul vendor (higher) — award-above-low needs a decision reason",
        scope_links: scope_links,
        valid_until: Date.current + 30
      )

      # Lower received quote so demos can exercise award-above-low without manual entry.
      # Expired valid_until also feeds OutlierAuditor expired_quote.
      low_quote = upsert_demo_quote!(
        tenant: tenant,
        revision: revision,
        package: package,
        vendor_name: "Peak Range Trucking Co",
        amount: "72000.00",
        notes: "Low bidder — missing traffic control & bonding (demo award-above-low); quote expired",
        scope_links: scope_links,
        valid_until: Date.current - 7
      )

      [ package, quote, low_quote ]
    end

    def upsert_demo_quote!(tenant:, revision:, package:, vendor_name:, amount:, notes:, scope_links:, valid_until: nil)
      quote = package.quotes.unscoped_for_tenant(tenant).find_or_initialize_by(vendor_name: vendor_name)
      # Leave awarded/rejected quotes alone so a walkthrough award survives re-seed.
      if quote.persisted? && quote.status.in?(%w[awarded rejected])
        quote.update!(valid_until: valid_until) if valid_until.present? && quote.valid_until.blank?
      else
        quote.assign_attributes(
          tenant: tenant,
          bid_revision: revision,
          quote_package: package,
          amount: amount,
          status: "received",
          replaces_self_perform: false,
          notes: notes,
          scope_links: scope_links,
          valid_until: valid_until
        )
        quote.save!
      end
      ensure_demo_quote_pdf!(quote)
      quote
    end

    def ensure_demo_quote_pdf!(quote)
      return if quote.pdf_attachment.attached?

      path = Rails.root.join("spec/fixtures/files/demo_subquote.pdf")
      raise "missing demo quote PDF fixture at #{path}" unless path.file?

      File.open(path, "rb") do |io|
        quote.pdf_attachment.attach(
          io: io,
          filename: "#{quote.vendor_name.parameterize}-quote.pdf",
          content_type: "application/pdf"
        )
      end
    end

    def print_credentials!(tenant, admin, estimator, viewer, bid, revision, proposal, package, upgrade_offer, prose_run, similar_run = nil, outlier_run = nil, quote_parse_run = nil)
      @io.puts ""
      @io.puts "=" * 60
      @io.puts "Demo workspace ready (idempotent)"
      @io.puts "=" * 60
      @io.puts "tenant_slug: #{tenant.slug}"
      @io.puts "admin:       #{admin.email_address} / #{PASSWORD} (role=#{admin.role})"
      @io.puts "estimator:   #{estimator.email_address} / #{PASSWORD} (role=#{estimator.role})"
      @io.puts "viewer:      #{viewer.email_address} / #{PASSWORD} (role=#{viewer.role}; read-only bids/margins)"
      @io.puts "bid:         ##{bid.id} #{bid.name} (project_code=#{bid.project_code})"
      @io.puts "revision:    ##{revision.id} status=#{revision.status} kit_v=#{revision.kit_revision&.version}"
      @io.puts "grid:        /bids/#{bid.id}/bid_revisions/#{revision.id}"
      @io.puts "workspace:   /workspace_profile (company hide standby + user Ctrl+D; " \
               "?division_key=#{DEMO_DIVISION_KEY} adds prod highlights)"
      @io.puts "summary:     /bids/#{bid.id}/bid_revisions/#{revision.id}/summary"
      @io.puts "assist:      /bids/#{bid.id}/bid_revisions/#{revision.id}/estimate_assist_runs"
      if similar_run
        @io.puts "assist_similar:/estimate_assist_runs/#{similar_run.id} (Apply structure ready — not applied)"
      end
      if outlier_run
        @io.puts "assist_outlier:/estimate_assist_runs/#{outlier_run.id} " \
                 "(Apply mob/demob + zero_dollar Open-in-grid ready — not applied)"
      end
      if quote_parse_run
        proposal_id = Array(quote_parse_run.suggestions)
          .detect { |s| s["code"] == "kit_change_proposal_opened" }
          &.dig("kit_change_proposal_id")
        @io.puts "assist_quote_parse:/estimate_assist_runs/#{quote_parse_run.id} " \
                 "(multi-op KitChangeProposal ##{proposal_id} open — not approved)"
      end
      if prose_run
        @io.puts "assist_prose:/estimate_assist_runs/#{prose_run.id} (applied → Generate Proposal prefills)"
      end
      @io.puts "proposal:    /kit_change_proposals/#{proposal.id} " \
               "(single-op EX-336 DiffSet — rebase warning when HEAD ahead of base)"
      @io.puts "quotes:      /bids/#{bid.id}/bid_revisions/#{revision.id}/quote_packages/#{package.id}"
      @io.puts "             (two received quotes + stub PDFs — award Rocky Mountain for decision_reason)"
      @io.puts "proposals:   /bids/#{bid.id}/bid_revisions/#{revision.id}/proposal_artifacts/new (freeze first)"
      if upgrade_offer
        @io.puts "kit_upgrade: /kit_upgrade_offers/#{upgrade_offer.id}"
      end
      @io.puts "dashboard:   /  (Demo walkthrough hub — deep-links for steps 0–7)"
      @io.puts "Sign-in:     /session/new  (enter tenant_slug + email + password)"
      @io.puts "=" * 60
    end
  end
end
