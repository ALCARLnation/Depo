# frozen_string_literal: true

module EstimateAssist
  # Applies a proposal_prose suggestion onto BidSummary draft fields used by proposal generation.
  class ApplyProse
    def self.call!(run:, suggestion_index:, by:)
      new(run, suggestion_index, by).call!
    end

    def initialize(run, suggestion_index, by)
      @run = run
      @index = Integer(suggestion_index.to_s, 10)
      raise ArgumentError, "invalid suggestion index" if @index.negative?
      @by = by
    end

    def call!
      @run.with_review_lock(by: @by) do |revision|
        raise Bids::FrozenError, "revision is frozen" if revision.frozen? || !revision.draft?

        apply!(revision)
      end
    end

    private

    def apply!(revision)
      raise ArgumentError, "run must be proposal_prose" unless @run.run_type == "proposal_prose"
      suggestion = Array(@run.suggestions)[@index]
      raise ArgumentError, "suggestion not found" if suggestion.blank?
      raise ArgumentError, "suggestion already applied" if suggestion["applied_at"].present?
      raise ArgumentError, "not a prose draft" unless suggestion["code"] == "prose_draft"

      BidRevision.transaction do
        revision.recalculate! if revision.bid_summary.nil? && revision.frozen_at.blank?
        summary = revision.bid_summary || revision.create_bid_summary!(tenant: revision.tenant)
        inclusions = Array(suggestion["inclusions"]).join("\n")
        exclusions = Array(suggestion["exclusions"]).join("\n")
        clarifications = Array(suggestion["clarifications"]).join("\n")

        summary.update!(
          proposal_inclusions: inclusions,
          proposal_exclusions: exclusions,
          proposal_clarifications: clarifications
        )

        mark_applied!(suggestion)
        AuditEvent.record!(
          action: "estimate_assist_run.prose_applied",
          auditable: @run,
          user: @by,
          payload: {
            suggestion_index: @index,
            bid_revision_id: revision.id,
            inclusion_lines: Array(suggestion["inclusions"]).size,
            exclusion_lines: Array(suggestion["exclusions"]).size
          }
        )
        summary
      end
    end

    def mark_applied!(suggestion)
      suggestions = Array(@run.suggestions).map(&:dup)
      row = suggestions[@index]
      row["applied_at"] = Time.current.iso8601
      row["applied_by_user_id"] = @by.id
      @run.update!(suggestions: suggestions)
    end
  end
end
