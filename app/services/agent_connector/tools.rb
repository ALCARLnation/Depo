# frozen_string_literal: true

module AgentConnector
  module Tools
    module_function

    def get_kit_summary(token:, tenant:, arguments:)
      kit = KitRevision.unscoped_for_tenant(tenant).published.order(version: :desc).first
      raise AgentConnector::Error, "no published kit" unless kit

      {
        data: {
          kit_revision_id: kit.id,
          version: kit.version,
          label: kit.label,
          cost_codes: kit.cost_codes.count,
          resources: kit.resources.count,
          assemblies: kit.assemblies.count
        },
        auditable: kit
      }
    end

    def search_past_bids(token:, tenant:, arguments:)
      query = arguments.fetch(:query).to_s
      like = "%#{ActiveRecord::Base.sanitize_sql_like(query.downcase)}%"
      bids = Bid.unscoped_for_tenant(tenant)
        .where("LOWER(name) LIKE ? OR LOWER(COALESCE(project_code, '')) LIKE ?", like, like)
        .order(updated_at: :desc)
        .limit(20)
        .map { |b| { id: b.id, name: b.name, project_code: b.project_code, status: b.status } }
      { data: { bids: bids }, auditable: nil }
    end

    def get_bid_structure(token:, tenant:, arguments:)
      revision = find_revision!(tenant, arguments.fetch(:bid_revision_id))
      structure = revision.bid_items.includes(activities: :activity_resources).map do |item|
        {
          id: item.id,
          owner_item_no: item.owner_item_no,
          description: item.description,
          item_type: item.item_type,
          qty: Bids::DecimalFormat.call(item.qty),
          activities: item.activities.map { |a|
            {
              id: a.id,
              description: a.description,
              calc_mode: a.calc_mode,
              resources: a.activity_resources.map { |ar| ar.resource_code }
            }
          }
        }
      end
      { data: { bid_revision_id: revision.id, items: structure }, auditable: revision }
    end

    def run_calc_preview(token:, tenant:, arguments:)
      revision = find_revision!(tenant, arguments.fetch(:bid_revision_id))
      raise AgentConnector::Error, "revision is frozen" if revision.frozen?

      preview = nil
      revision.with_lock(requires_new: true) do
        Calc::Engine.recalculate!(revision)
        summary = revision.reload.bid_summary
        preview = {
          bid_revision_id: revision.id,
          direct_cost: Bids::DecimalFormat.call(summary&.direct_cost, 2),
          total_bid_price: Bids::DecimalFormat.call(summary&.total_bid_price, 2),
          markup_pct: Bids::DecimalFormat.call(revision.markup_pct, 4)
        }
        raise ActiveRecord::Rollback
      end
      { data: { preview: preview, dry_run: true }, auditable: revision }
    end

    def propose_kit_diff(token:, tenant:, arguments:)
      kit = KitRevision.unscoped_for_tenant(tenant).published.order(version: :desc).first
      raise AgentConnector::Error, "no published kit" unless kit

      proposal = KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: kit,
        author_type: "ai_agent",
        author_user: token.created_by_user,
        title: arguments.fetch(:title),
        rationale: arguments.fetch(:rationale),
        evidence_refs: [ { "source" => "agent_connector", "agent_token_id" => token.id } ],
        diff_set: Array(arguments.fetch(:diff_set))
      )
      {
        data: { kit_change_proposal_id: proposal.id, status: proposal.status },
        auditable: proposal,
        resulting_proposal_id: proposal.id
      }
    end

    def create_estimate_assist_suggestions(token:, tenant:, arguments:)
      revision = find_revision!(tenant, arguments.fetch(:bid_revision_id))
      run_type = arguments.fetch(:run_type).to_s
      raise AgentConnector::Error, "invalid run_type" unless EstimateAssistRun::RUN_TYPES.include?(run_type)

      run = EstimateAssistRun.create!(
        tenant: tenant,
        bid_revision: revision,
        requested_by: token.created_by_user,
        run_type: run_type,
        input: arguments[:input] || {},
        status: "pending"
      )
      run.perform!
      {
        data: { estimate_assist_run_id: run.id, status: run.status, suggestions: run.suggestions },
        auditable: run
      }
    end

    def propose_workspace_patch(token:, tenant:, arguments:)
      patches = if arguments[:patches].present?
        Array(arguments[:patches])
      elsif arguments[:command].present?
        WorkspaceProfiles::CommandBar.call(command: arguments[:command]).patches
      else
        raise AgentConnector::Error, "patches or command required"
      end

      # Preview only — never apply from the connector.
      {
        data: {
          preview_only: true,
          patches: patches,
          message: "Workspace patch preview; apply via UI WorkspaceProfile command bar / PatchApplier."
        },
        auditable: nil
      }
    end

    def find_revision!(tenant, id)
      BidRevision.unscoped_for_tenant(tenant).find(EstimateInput.id(id))
    rescue ActiveRecord::RecordNotFound, ArgumentError
      raise AgentConnector::Error, "bid_revision not found in tenant"
    end
  end
end
