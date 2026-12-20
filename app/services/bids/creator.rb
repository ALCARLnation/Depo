# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Bids
  # Creates a Bid + draft BidRevision pinned to a published KitRevision with frozen snapshots.
  class Creator
    DEFAULT_BOND_TIERS = [
      { "up_to" => "500000.00", "rate" => "0.0120" },
      { "up_to" => "2500000.00", "rate" => "0.0085" },
      { "above" => "2500000.00", "rate" => "0.0065" }
    ].freeze


    def self.call!(tenant:, name:, project_code: nil, kit_revision: nil, markup_pct: "0.1000")
      new(tenant:, name:, project_code:, kit_revision:, markup_pct:).call!
    end

    def initialize(tenant:, name:, project_code:, kit_revision:, markup_pct:)
      @tenant = tenant
      @name = name
      @project_code = project_code
      @kit = kit_revision || KitRevision.published.order(version: :desc).first
      @markup_pct = EstimateInput.decimal(:markup_pct, markup_pct)
    end

    def call!
      raise "published kit required" if @kit.blank?

      Bid.transaction do
        bid = Bid.create!(
          tenant: @tenant,
          name: @name,
          project_code: @project_code,
          status: "open"
        )

        revision = bid.bid_revisions.create!(
          tenant: @tenant,
          kit_revision: @kit,
          revision_number: 1,
          status: "draft",
          markup_pct: @markup_pct,
          spread_method: "pro_rata_cost",
          burden_snapshot: burden_snapshot,
          bond_tiers: DEFAULT_BOND_TIERS,
          shift_calendars: shift_calendars_snapshot
        )

        AuditEvent.record!(action: "bid.created", auditable: bid, payload: { revision_id: revision.id })
        bid
      end
    end

    private

    def burden_snapshot
      table = @kit.burden_tables.order(:id).first
      return { "payroll_tax_pct" => "0", "workers_comp_pct" => "0", "union_fringe_per_hr" => "0" } if table.nil?

      {
        "payroll_tax_pct" => table.payroll_tax_pct.to_s("F"),
        "workers_comp_pct" => table.workers_comp_pct.to_s("F"),
        "union_fringe_per_hr" => table.union_fringe_per_hr.to_s("F"),
        "ot_multiplier" => table.ot_multiplier.to_s("F"),
        "dt_multiplier" => table.dt_multiplier.to_s("F")
      }
    end

    def shift_calendars_snapshot
      @kit.shift_calendars.each_with_object({}) do |shift, hash|
        hash[shift.code] = {
          "default_shift_hrs" => shift.default_shift_hrs.to_s("F"),
          "st_hrs_per_shift" => shift.st_hrs_per_shift.to_s("F"),
          "ot_hrs_per_shift" => shift.ot_hrs_per_shift.to_s("F"),
          "days_per_week" => shift.days_per_week
        }
      end
    end
  end
end
