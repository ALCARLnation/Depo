# frozen_string_literal: true

require "csv"

module Bids
  # Exports estimate hierarchy to CSV with string decimals.
  # Parity with JsonExporter: export_kind, summary totals, sold/spread on items.
  # Draft → estimate_snapshot; frozen → winning_budget.
  class CsvExporter
    HEADERS = %w[
      level owner_item_no description qty unit production_rate resource_code resource_class
      base_rate extended_cost direct_cost spread_allocation sold_unit_price balanced_unit_price
      lineage calc_mode
    ].freeze

    def self.call(bid_revision)
      new(bid_revision).to_csv
    end

    def initialize(bid_revision)
      @revision = bid_revision
    end

    def to_csv
      CSV.generate do |csv|
        csv << HEADERS
        write_meta!(csv)
        write_summary!(csv)
        write_items!(csv)
      end
    end

    private

    def export_kind
      @revision.frozen? ? "winning_budget" : "estimate_snapshot"
    end

    def write_meta!(csv)
      csv << row(
        level: "meta",
        description: "export_kind",
        calc_mode: export_kind
      )
      csv << row(
        level: "meta",
        description: "spread_method",
        calc_mode: @revision.spread_method
      )
      csv << row(
        level: "meta",
        description: "winning_budget",
        calc_mode: @revision.frozen? ? "true" : "false"
      )
    end

    def write_summary!(csv)
      summary = @revision.bid_summary
      return unless summary

      {
        "direct_cost" => dec(summary.direct_cost, 2),
        "indirect_cost" => dec(summary.indirect_cost, 2),
        "markup_total" => dec(summary.markup_total, 2),
        "profit_total" => dec(summary.profit_total, 2),
        "tax_cost" => dec(summary.tax_cost, 2),
        "bond_cost" => dec(summary.bond_cost, 2),
        "unbalanced_adjustments" => dec(summary.unbalanced_adjustments, 2),
        "total_bid_price" => dec(summary.total_bid_price, 2),
        "margin_pct" => dec(summary.margin_pct, 4)
      }.each do |label, value|
        csv << row(level: "summary", description: label, direct_cost: value)
      end
    end

    def write_items!(csv)
      @revision.bid_items.includes(activities: :activity_resources).order(:position, :id).each do |item|
        csv << row(
          level: "bid_item",
          owner_item_no: item.owner_item_no,
          description: item.description,
          qty: dec(item.qty),
          unit: item.unit,
          direct_cost: dec(item.direct_cost, 2),
          spread_allocation: dec(item.spread_allocation, 2),
          sold_unit_price: item.sold_unit_price && dec(item.sold_unit_price),
          balanced_unit_price: item.balanced_unit_price && dec(item.balanced_unit_price),
          calc_mode: item.item_type
        )
        item.activities.sort_by { |a| [ a.position, a.id ] }.each do |activity|
          csv << row(
            level: "activity",
            owner_item_no: item.owner_item_no,
            description: activity.description,
            qty: dec(activity.qty),
            unit: activity.unit,
            production_rate: activity.production_rate && dec(activity.production_rate),
            direct_cost: dec(activity.direct_cost, 2),
            spread_allocation: dec(activity.spread_allocation, 2),
            calc_mode: activity.calc_mode
          )
          activity.activity_resources.sort_by { |r| [ r.position, r.id ] }.each do |ar|
            csv << row(
              level: "resource",
              owner_item_no: item.owner_item_no,
              description: ar.resource_code,
              qty: dec(ar.qty),
              resource_code: ar.resource_code,
              resource_class: ar.resource_class,
              base_rate: dec(ar.base_rate),
              extended_cost: dec(ar.extended_cost, 2),
              lineage: ar.rate_source_lineage,
              calc_mode: ar.resource_class
            )
          end
        end
      end
    end

    def row(**attrs)
      HEADERS.map { |h| attrs[h.to_sym] }
    end

    def dec(value, scale = 4)
      Bids::DecimalFormat.call(value, scale)
    end
  end
end
