# frozen_string_literal: true

module EstimateAssist
  # Drafts inclusions / exclusions / clarifications from bid scope (deterministic MVP prose).
  class ProposalProse
    def self.call(bid_revision)
      new(bid_revision).call
    end

    def initialize(bid_revision)
      @revision = bid_revision
    end

    def call
      items = @revision.bid_items.order(:position, :id)
      direct = items.select(&:direct?)
      indirect = items.reject(&:direct?)

      inclusions = direct.map { |i| "#{i.owner_item_no}: #{i.description} (#{Bids::DecimalFormat.call(i.qty)} #{i.unit})" }
      exclusions = [
        "Owner-furnished materials not listed in scope",
        "Hazardous materials discovery / remediation",
        "Work outside normal shift calendar unless noted"
      ]
      clarifications = []
      clarifications << "Indirect / spread items: #{indirect.map(&:owner_item_no).join(', ')}" if indirect.any?
      clarifications << "Markup #{Bids::DecimalFormat.call(@revision.markup_pct, 2)} applied per bid assumptions."
      clarifications << "Bond tiers per revision bond schedule." if @revision.bond_tiers.present?

      [
        {
          "source" => "proposal_prose",
          "severity" => "info",
          "code" => "prose_draft",
          "message" => "Draft proposal prose generated from revision scope.",
          "inclusions" => inclusions,
          "exclusions" => exclusions,
          "clarifications" => clarifications
        }
      ]
    end
  end
end
