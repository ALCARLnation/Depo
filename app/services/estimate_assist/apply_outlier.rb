# frozen_string_literal: true

module EstimateAssist
  # Applies actionable outlier_scan suggestions onto a draft BidRevision.
  # missing_mob / missing_demob → insert a lump-sum direct BidItem placeholder.
  class ApplyOutlier
    INSERTABLE = {
      "missing_mob" => {
        owner_item_no: "MOB",
        description: "Mobilization"
      },
      "missing_demob" => {
        owner_item_no: "DEMOB",
        description: "Demobilization"
      }
    }.freeze

    def self.call!(run:, suggestion_index:, by:)
      new(run, suggestion_index, by).call!
    end

    def initialize(run, suggestion_index, by)
      @run = run
      @index = suggestion_index.to_i
      @by = by
    end

    def call!
      raise ArgumentError, "run must be outlier_scan" unless @run.run_type == "outlier_scan"
      raise ArgumentError, "run must be completed" unless @run.completed?

      prev_tenant = Current.tenant
      Current.tenant = @run.tenant
      revision = BidRevision.unscoped_for_tenant(@run.tenant).find(@run.bid_revision_id)
      raise Bids::FrozenError, "revision is frozen" if revision.frozen_at.present?

      suggestion = Array(@run.suggestions)[@index]
      raise ArgumentError, "suggestion not found" if suggestion.blank?
      raise ArgumentError, "suggestion already applied" if suggestion["applied_at"].present?

      template = INSERTABLE[suggestion["code"]]
      raise ArgumentError, "suggestion is not auto-applicable" if template.blank?

      BidRevision.transaction do
        item = revision.bid_items.create!(
          tenant: revision.tenant,
          owner_item_no: unique_owner_item_no(revision, template[:owner_item_no]),
          description: template[:description],
          qty: "1.0000",
          unit: "LS",
          item_type: "direct",
          position: revision.bid_items.maximum(:position).to_i + 1
        )
        revision.recalculate!

        mark_applied!(suggestion, item)
        AuditEvent.record!(
          action: "estimate_assist_run.outlier_applied",
          auditable: @run,
          user: @by,
          payload: {
            suggestion_index: @index,
            code: suggestion["code"],
            bid_item_id: item.id
          }
        )
        item
      end
    ensure
      Current.tenant = prev_tenant
    end

    private

    def unique_owner_item_no(revision, base)
      existing = revision.bid_items.pluck(:owner_item_no)
      return base unless existing.include?(base)

      n = 2
      loop do
        candidate = "#{base}-#{n}"
        return candidate unless existing.include?(candidate)

        n += 1
      end
    end

    def mark_applied!(suggestion, item)
      suggestions = Array(@run.suggestions).map(&:dup)
      row = suggestions[@index]
      row["applied_at"] = Time.current.iso8601
      row["applied_to_bid_item_id"] = item.id
      row["applied_by_user_id"] = @by.id
      @run.update!(suggestions: suggestions)
    end
  end
end
