# frozen_string_literal: true

module Bids
  # Frozen winning-budget JSON export stub (Architecture Ops/PM MVP).
  # String decimals only — no Float. Draft revisions export as estimate_snapshot.
  class JsonExporter
    FORMAT = "living_estimate.winning_budget.v1"

    def self.call(bid_revision)
      new(bid_revision).to_h
    end

    def self.to_json(bid_revision)
      JSON.pretty_generate(call(bid_revision))
    end

    def initialize(bid_revision)
      @revision = bid_revision
      @bid = bid_revision.bid
    end

    def to_h
      summary = @revision.bid_summary
      {
        "format" => FORMAT,
        "export_kind" => @revision.frozen? ? "winning_budget" : "estimate_snapshot",
        "winning_budget" => @revision.frozen?,
        "exported_at" => Time.current.utc.iso8601,
        "bid" => {
          "id" => @bid.id,
          "name" => @bid.name,
          "project_code" => @bid.project_code,
          "status" => @bid.status
        },
        "revision" => {
          "id" => @revision.id,
          "revision_number" => @revision.revision_number,
          "status" => @revision.status,
          "frozen" => @revision.frozen?,
          "frozen_at" => @revision.frozen_at&.utc&.iso8601,
          "kit_revision_id" => @revision.kit_revision_id,
          "kit_version" => @revision.kit_revision&.version,
          "markup_pct" => dec(@revision.markup_pct),
          "profit_pct" => dec(@revision.profit_pct),
          "tax_pct" => dec(@revision.tax_pct),
          "spread_method" => @revision.spread_method
        },
        "summary" => summary && {
          "direct_cost" => dec(summary.direct_cost, 2),
          "indirect_cost" => dec(summary.indirect_cost, 2),
          "markup_total" => dec(summary.markup_total, 2),
          "profit_total" => dec(summary.profit_total, 2),
          "bond_cost" => dec(summary.bond_cost, 2),
          "tax_cost" => dec(summary.tax_cost, 2),
          "unbalanced_adjustments" => dec(summary.unbalanced_adjustments, 2),
          "total_bid_price" => dec(summary.total_bid_price, 2),
          "margin_pct" => dec(summary.margin_pct, 4),
          "strategy_notes" => summary.strategy_notes,
          "unbalance_rationale" => summary.unbalance_rationale
        },
        "spread_allocations" => spread_allocations_payload,
        "items" => items_payload
      }
    end

    private

    def spread_allocations_payload
      @revision.spread_allocations.includes(:source_bid_item).order(:id).map do |alloc|
        src = alloc.source_bid_item
        {
          "source_owner_item_no" => src.owner_item_no,
          "source_description" => src.description,
          "method" => alloc.method,
          "amount" => dec(alloc.amount, 2)
        }
      end
    end

    def items_payload
      @revision.bid_items.includes(activities: :activity_resources).order(:position, :id).map do |item|
        {
          "owner_item_no" => item.owner_item_no,
          "description" => item.description,
          "qty" => dec(item.qty),
          "unit" => item.unit,
          "item_type" => item.item_type,
          "direct_cost" => dec(item.direct_cost, 2),
          "spread_allocation" => dec(item.spread_allocation, 2),
          "balanced_unit_price" => dec(item.balanced_unit_price),
          "sold_unit_price" => dec(item.sold_unit_price),
          "activities" => item.activities.sort_by { |a| [ a.position, a.id ] }.map { |a| activity_payload(a) }
        }
      end
    end

    def activity_payload(activity)
      {
        "description" => activity.description,
        "qty" => dec(activity.qty),
        "unit" => activity.unit,
        "calc_mode" => activity.calc_mode,
        "production_rate" => dec(activity.production_rate),
        "direct_cost" => dec(activity.direct_cost, 2),
        "spread_allocation" => dec(activity.spread_allocation, 2),
        "resources" => activity.activity_resources.sort_by { |r| [ r.position, r.id ] }.map { |ar|
          {
            "resource_code" => ar.resource_code,
            "resource_class" => ar.resource_class,
            "qty" => dec(ar.qty),
            "base_rate" => dec(ar.base_rate),
            "extended_cost" => dec(ar.extended_cost, 2),
            "rate_source_lineage" => ar.rate_source_lineage
          }
        }
      }
    end

    def dec(value, scale = 4)
      Bids::DecimalFormat.call(value, scale)
    end
  end
end
