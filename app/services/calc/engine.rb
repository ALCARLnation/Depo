# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Calc
  # Single authoritative cost engine. Money/qty/rates use BigDecimal only — never Float.
  class Engine
    DEFAULT_SHIFT = {
      "default_shift_hrs" => "8.0",
      "st_hrs_per_shift" => "8.0",
      "ot_hrs_per_shift" => "0.0"
    }.freeze

    def self.recalculate!(bid_revision)
      new(bid_revision).recalculate!
    end

    def self.d(value)
      BigDecimal(value.to_s)
    end

    def initialize(bid_revision)
      @revision = bid_revision
      @burden = (bid_revision.burden_snapshot || {}).with_indifferent_access
      @shifts = (bid_revision.shift_calendars || {}).with_indifferent_access
    end

    def recalculate!
      raise Bids::FrozenError, "cannot recalculate frozen revision" if @revision.frozen_at.present?

      BidRevision.transaction do
        direct_activities = []
        indirect_total = d("0")

        @revision.bid_items.includes(activities: :activity_resources).order(:position, :id).each do |item|
          item_direct = d("0")
          use_lump = item.indirect? && item.lump_amount.present?

          item.activities.sort_by { |a| [ a.position, a.id ] }.each do |activity|
            result = calculate_activity(activity)
            activity.update!(
              duration_hours: result[:duration_hours],
              st_hours: result[:st_hours],
              ot_hours: result[:ot_hours],
              labor_cost: result[:labor_cost],
              equipment_cost: result[:equipment_cost],
              material_cost: result[:material_cost],
              direct_cost: result[:direct_cost],
              spread_allocation: d("0")
            )
            result[:resource_costs].each do |ar_id, cost|
              ActivityResource.where(id: ar_id).update_all(extended_cost: cost)
            end

            if item.direct?
              item_direct += result[:direct_cost]
              direct_activities << activity
            elsif item.indirect? && !use_lump
              # Activity-priced indirects only — lump items must not double-count children.
              indirect_total += result[:direct_cost]
            end
          end

          if use_lump
            lump = d(item.lump_amount).round(2)
            indirect_total += lump
            item.update!(direct_cost: lump, spread_allocation: d("0"))
          elsif item.direct?
            item.update!(direct_cost: item_direct.round(2), spread_allocation: d("0"))
          else
            item.update!(
              direct_cost: item.activities.sum { |a| d(a.direct_cost) }.round(2),
              spread_allocation: d("0")
            )
          end
        end

        direct_activities = Activity.where(id: direct_activities.map(&:id)).includes(:bid_item).to_a
        direct_total = direct_activities.sum { |a| d(a.direct_cost) }.round(2)
        indirect_total = indirect_total.round(2)

        allocate_spreads!(direct_activities, direct_total, indirect_total)

        markup = ((direct_total + indirect_total) * d(@revision.markup_pct)).round(2)
        profit = ((direct_total + indirect_total) * d(@revision.profit_pct)).round(2)
        taxable = (direct_total + indirect_total + markup + profit).round(2)
        tax = (taxable * d(@revision.tax_pct)).round(2)
        pre_bond = taxable + tax
        total = Bond.solve_total_with_bond(pre_bond, @revision.bond_tiers)
        bond = (total - pre_bond).round(2)

        persist_balanced_unit_prices!(total, direct_total, indirect_total)
        unbalanced = unbalanced_adjustment_total

        summary = @revision.bid_summary || @revision.build_bid_summary(tenant: @revision.tenant)
        summary.update!(
          tenant: @revision.tenant,
          direct_cost: direct_total,
          indirect_cost: indirect_total,
          markup_total: markup,
          subtotal_pre_bond: pre_bond,
          bond_cost: bond,
          tax_cost: tax,
          profit_total: profit,
          unbalanced_adjustments: unbalanced,
          total_bid_price: total,
          margin_pct: margin_pct(direct_total, indirect_total + tax, total)
        )
        summary
      end
    end

    private

    def d(value) = self.class.d(value)

    def calculate_activity(activity)
      duration = duration_hours_for(activity)
      shift = shift_for(activity)
      st, ot = Duration.split_shift_hours(duration, shift)

      labor = d("0")
      equipment = d("0")
      material = d("0")
      other = d("0")
      resource_costs = {}

      activity.activity_resources.each do |ar|
        cost =
          case ar.resource_class
          when "labor"
            Labor.cost(
              base_rate: ar.base_rate,
              st_hours: st * d(ar.qty) * d(ar.utilization_factor),
              ot_hours: ot * d(ar.qty) * d(ar.utilization_factor),
              burden: @burden
            )
          when "equipment"
            Equipment.cost(activity_resource: ar, duration_hours: duration)
          when "material"
            Material.cost(activity_resource: ar, activity_qty: activity.qty)
          when "subcontract", "trucking", "other"
            other_resource_cost(ar, duration)
          else
            d("0")
          end

        resource_costs[ar.id] = cost
        case ar.resource_class
        when "labor" then labor += cost
        when "equipment" then equipment += cost
        when "material" then material += cost
        when "subcontract", "trucking", "other" then other += cost
        end
      end

      material += d(activity.materials_lump).round(2) if activity.materials_lump.present?

      {
        duration_hours: duration.round(4),
        st_hours: st.round(4),
        ot_hours: ot.round(4),
        labor_cost: labor.round(2),
        equipment_cost: equipment.round(2),
        material_cost: material.round(2),
        direct_cost: (labor + equipment + material + other).round(2),
        resource_costs: resource_costs
      }
    end

    def other_resource_cost(ar, duration)
      qty = d(ar.qty) * d(ar.utilization_factor)
      rate = d(ar.base_rate)
      unit = ar.resource&.unit.to_s.upcase
      if unit == "HR"
        (rate * d(duration) * qty).round(2)
      else
        (rate * qty).round(2)
      end
    end

    def duration_hours_for(activity)
      case activity.calc_mode
      when "fixed_hours"
        d(activity.duration_hours).nonzero? || d(activity.qty)
      when "direct_qty"
        d(activity.qty)
      when "production"
        rate = d(activity.production_rate)
        raise ArgumentError, "production_rate required" if rate <= 0

        qty = d(activity.qty)
        case activity.production_unit
        when "units_per_hr"
          fleet = activity.fleet_qty.present? ? d(activity.fleet_qty) : d("1")
          (qty / (rate * fleet)).round(4)
        when "units_per_day"
          shift = shift_for(activity)
          hrs_per_day = d(shift[:default_shift_hrs] || shift["default_shift_hrs"] || 8)
          days = (qty / rate).round(4)
          (days * hrs_per_day).round(4)
        when "hrs_per_unit"
          (qty * rate).round(4)
        else
          (qty / rate).round(4)
        end
      else
        raise "unknown calc_mode #{activity.calc_mode}"
      end
    end

    def shift_for(activity)
      key = activity.shift_calendar_key
      if key.present?
        shift = @shifts[key] || @shifts[key.to_s]
        return shift.with_indifferent_access if shift.present?
      end

      DEFAULT_SHIFT.with_indifferent_access
    end

    def allocate_spreads!(direct_activities, direct_total, indirect_total)
      @revision.spread_allocations.delete_all
      return if direct_activities.empty? || indirect_total.zero? || direct_total <= 0

      case @revision.spread_method
      when "pro_rata_cost", "pro_rata_labor"
        labor = @revision.spread_method == "pro_rata_labor"
        weights = direct_activities.to_h { |a| [ a.id, d(labor ? a.labor_cost : a.direct_cost) ] }
        basis = weights.values.sum
        raise ArgumentError, "Labor allocation requires direct labor" if basis.zero?

        allocated = d("0")
        sorted = direct_activities.reject { |a| weights[a.id].zero? }.sort_by { |a| [ a.bid_item.position, a.position, a.id ] }
        sorted[0...-1].each do |activity|
          share = (indirect_total * weights.fetch(activity.id) / basis).round(2)
          activity.update!(spread_allocation: share)
          activity.bid_item.update!(
            spread_allocation: (d(activity.bid_item.spread_allocation) + share).round(2)
          )
          allocated += share
        end
        remainder = (indirect_total - allocated).round(2)
        last = sorted.last
        last.update!(spread_allocation: remainder)
        last.bid_item.update!(
          spread_allocation: (d(last.bid_item.spread_allocation) + remainder).round(2)
        )
      else
        raise "spread method #{@revision.spread_method} not implemented in M2"
      end

      @revision.bid_items.where(item_type: "indirect").find_each do |src|
        @revision.spread_allocations.create!(
          tenant: @revision.tenant,
          source_bid_item: src,
          method: @revision.spread_method,
          amount: src.direct_cost
        )
      end
    end

    def persist_balanced_unit_prices!(total_bid_price, direct_total, indirect_total)
      cost_base = (direct_total + indirect_total).round(2)
      @revision.bid_items.find_each do |item|
        next unless item.direct?
        if d(item.qty) <= 0
          item.update!(balanced_unit_price: d("0"))
          next
        end

        if cost_base <= 0
          item.update!(balanced_unit_price: d("0"))
          next
        end

        item_base = (d(item.direct_cost) + d(item.spread_allocation)).round(2)
        share = (total_bid_price * item_base / cost_base).round(2)
        item.update!(balanced_unit_price: (share / d(item.qty)).round(4))
      end
    end

    def unbalanced_adjustment_total
      total = d("0")
      @revision.bid_items.find_each do |item|
        next unless item.direct?
        next if item.sold_unit_price.blank? || item.balanced_unit_price.blank?

        total += ((d(item.sold_unit_price) - d(item.balanced_unit_price)) * d(item.qty)).round(2)
      end
      total.round(2)
    end

    def margin_pct(direct, indirect, total)
      return nil if total <= 0

      ((total - direct - indirect) / total).round(4)
    end
  end
end
