# frozen_string_literal: true

module Kits
  module DiffSet
    class Applier
      def initialize(proposal, reviewer:)
        @proposal = proposal
        @reviewer = reviewer
        @tenant = proposal.tenant
      end

      def approve!
        KitChangeProposal.transaction do
          new_kit = clone_kit_from(@proposal.base_kit_revision)
          apply_ops!(new_kit, @proposal.diff_set)
          new_kit.publish!(by: @reviewer)

          @proposal.update!(
            status: "approved",
            reviewed_by: @reviewer,
            reviewed_at: Time.current,
            resulting_kit_revision: new_kit
          )

          AuditEvent.record!(
            action: "kit_change_proposal.approved",
            auditable: @proposal,
            payload: {
              resulting_version: new_kit.version,
              ops: Kits::DiffSet.preview(@proposal.diff_set)
            }
          )
          new_kit
        end
      end

      def revert!
        KitChangeProposal.transaction do
          inverse = Kits::DiffSet.invert(@proposal.diff_set)
          raise "cannot invert proposal ops" if inverse.blank?

          new_kit = clone_kit_from(@proposal.resulting_kit_revision)
          apply_ops!(new_kit, inverse)
          new_kit.publish!(by: @reviewer)

          revert_proposal = KitChangeProposal.create!(
            tenant: @tenant,
            base_kit_revision: @proposal.resulting_kit_revision,
            resulting_kit_revision: new_kit,
            author_type: "user",
            author_user: @reviewer,
            status: "reverted",
            title: "Revert: #{@proposal.title}",
            rationale: "Inverse ops of proposal ##{@proposal.id}",
            evidence_refs: [ { "reverts_proposal_id" => @proposal.id } ],
            diff_set: inverse,
            reviewed_by: @reviewer,
            reviewed_at: Time.current
          )

          @proposal.update!(status: "reverted")

          AuditEvent.record!(
            action: "kit_change_proposal.reverted",
            auditable: @proposal,
            payload: { revert_proposal_id: revert_proposal.id, resulting_version: new_kit.version }
          )
          new_kit
        end
      end

      private

      def clone_kit_from(source)
        version = KitRevision.next_version_for(@tenant)
        kit = KitRevision.create!(
          tenant: @tenant,
          version: version,
          status: "draft",
          label: "v#{version} from v#{source.version}",
          ops_log: []
        )

        source.burden_tables.find_each do |b|
          kit.burden_tables.create!(b.attributes.except("id", "kit_revision_id", "created_at", "updated_at"))
        end
        source.shift_calendars.find_each do |s|
          kit.shift_calendars.create!(s.attributes.except("id", "kit_revision_id", "created_at", "updated_at"))
        end
        source.cost_codes.find_each do |c|
          kit.cost_codes.create!(c.attributes.except("id", "kit_revision_id", "created_at", "updated_at"))
        end

        burden_by_code = kit.burden_tables.index_by(&:code)
        shift_by_code = kit.shift_calendars.index_by(&:code)

        source.resources.find_each do |r|
          kit.resources.create!(
            r.attributes.except("id", "kit_revision_id", "burden_table_id", "created_at", "updated_at").merge(
              "burden_table_id" => r.burden_table && burden_by_code[r.burden_table.code]&.id
            )
          )
        end

        resource_by_code = kit.resources.index_by(&:code)
        source.crews.find_each do |crew|
          new_crew = kit.crews.create!(
            code: crew.code,
            description: crew.description,
            default_shift_calendar: crew.default_shift_calendar && shift_by_code[crew.default_shift_calendar.code],
            tenant: @tenant
          )
          crew.crew_members.find_each do |m|
            new_crew.crew_members.create!(
              tenant: @tenant,
              resource: resource_by_code.fetch(m.resource.code),
              qty: m.qty,
              utilization_factor: m.utilization_factor
            )
          end
        end

        source.assemblies.find_each do |a|
          kit.assemblies.create!(a.attributes.except("id", "kit_revision_id", "created_at", "updated_at"))
        end
        source.formula_rules.find_each do |f|
          kit.formula_rules.create!(f.attributes.except("id", "kit_revision_id", "created_at", "updated_at"))
        end
        source.proposal_templates.find_each do |p|
          kit.proposal_templates.create!(p.attributes.except("id", "kit_revision_id", "created_at", "updated_at"))
        end

        kit
      end

      def apply_ops!(kit, ops)
        Array(ops).each do |raw|
          op = raw.with_indifferent_access
          case op[:op]
          when "upsert_cost_code"
            record = kit.cost_codes.find_or_initialize_by(code: op[:code], tenant: @tenant)
            record.update!(
              description: op[:description],
              cost_class: op[:cost_class],
              tenant: @tenant
            )
          when "update_resource_rate"
            resource = kit.resources.find_by!(code: op[:code])
            resource.update!(
              {
                base_rate: op[:base_rate],
                operating_rate: op[:operating_rate],
                ownership_rate: op[:ownership_rate],
                standby_rate: op[:standby_rate]
              }.compact
            )
          when "upsert_crew"
            crew = kit.crews.find_or_initialize_by(code: op[:code], tenant: @tenant)
            shift = op[:default_shift_calendar_code].present? ? kit.shift_calendars.find_by!(code: op[:default_shift_calendar_code]) : nil
            crew.update!(description: op[:description], default_shift_calendar: shift, tenant: @tenant)
            crew.crew_members.destroy_all
            Array(op[:members]).each do |member|
              m = member.with_indifferent_access
              crew.crew_members.create!(
                tenant: @tenant,
                resource: kit.resources.find_by!(code: m[:resource_code]),
                qty: m[:qty],
                utilization_factor: m[:utilization_factor] || "1.0"
              )
            end
          when "upsert_assembly"
            assembly = kit.assemblies.find_or_initialize_by(code: op[:code], tenant: @tenant)
            assembly.update!(
              description: op[:description],
              structure: op[:structure] || {},
              tenant: @tenant
            )
          when "update_formula_rule"
            rule = kit.formula_rules.find_or_initialize_by(code: op[:code], tenant: @tenant)
            rule.update!(
              expression: op[:expression],
              rule_type: op[:rule_type] || rule.rule_type || "other",
              description: op[:description] || rule.description,
              tenant: @tenant
            )
          when "update_proposal_template"
            tmpl = kit.proposal_templates.find_or_initialize_by(code: op[:code], tenant: @tenant)
            tmpl.update!(
              name: op[:name] || tmpl.name || op[:code],
              body_html: op[:body_html] || tmpl.body_html || "",
              template_version: (tmpl.template_version || 0) + 1,
              tenant: @tenant
            )
          else
            raise "unknown op #{op[:op]}"
          end
          kit.ops_log = Array(kit.ops_log) + [ op ]
          kit.save!
        end
      end
    end
  end
end
