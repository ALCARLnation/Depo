# frozen_string_literal: true

require "csv"
require "bigdecimal"
require "bigdecimal/util"

module Bids
  # Imports owner BidItems from CSV (owner_item_no, description, qty, unit, item_type).
  class CsvImporter
    HEADERS = %w[owner_item_no description qty unit item_type].freeze

    def self.call!(bid_revision:, io:)
      new(bid_revision, io).call!
    end

    def initialize(bid_revision, io)
      @revision = bid_revision
      @io = io
    end

    def call!
      @revision.with_lock(requires_new: true) { perform_locked! }
    end

    private

    def perform_locked!
      raise Bids::FrozenError, "revision is frozen" if @revision.frozen?

      table = CSV.parse(@io.read, headers: true)
      raise ArgumentError, "CSV missing headers" if table.headers.blank?

      BidRevision.transaction do
        position = @revision.bid_items.maximum(:position).to_i
        table.each do |row|
          position += 1
          @revision.bid_items.create!(
            tenant: @revision.tenant,
            owner_item_no: row["owner_item_no"].to_s.strip,
            description: row["description"].to_s.strip,
            qty: EstimateInput.decimal(:qty, row["qty"], positive: true),
            unit: (row["unit"].presence || "LS").to_s.strip,
            item_type: (row["item_type"].presence || "direct").to_s.strip,
            position: position
          )
        end
        @revision.recalculate!
        AuditEvent.record!(
          action: "bid_revision.csv_imported",
          auditable: @revision,
          payload: { rows: table.size }
        )
      end

      @revision
    end
  end
end
