# frozen_string_literal: true

require "csv"

module Bids
  # Exports estimate hierarchy to CSV with string decimals.
  class CsvExporter
    HEADERS = %w[
      level owner_item_no description qty unit production_rate resource_code resource_class
      base_rate extended_cost direct_cost lineage calc_mode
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
        @revision.bid_items.includes(activities: :activity_resources).order(:position, :id).each do |item|
          csv << [
            "bid_item", item.owner_item_no, item.description, dec(item.qty), item.unit,
            nil, nil, nil, nil, nil, dec(item.direct_cost, 2), nil, item.item_type
          ]
          item.activities.sort_by { |a| [ a.position, a.id ] }.each do |activity|
            csv << [
              "activity", item.owner_item_no, activity.description, dec(activity.qty), activity.unit,
              activity.production_rate && dec(activity.production_rate), nil, nil, nil, nil,
              dec(activity.direct_cost, 2), nil, activity.calc_mode
            ]
            activity.activity_resources.sort_by { |r| [ r.position, r.id ] }.each do |ar|
              csv << [
                "resource", item.owner_item_no, ar.resource_code, dec(ar.qty), nil, nil,
                ar.resource_code, ar.resource_class, dec(ar.base_rate), dec(ar.extended_cost, 2),
                nil, ar.rate_source_lineage, ar.resource_class
              ]
            end
          end
        end
      end
    end

    private

    def dec(value, scale = 4)
      Bids::DecimalFormat.call(value, scale)
    end
  end
end
