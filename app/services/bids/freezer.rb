# frozen_string_literal: true

module Bids
  # Immutably freezes a BidRevision (submitted). Calc and patches are blocked thereafter.
  class Freezer
    def self.call!(bid_revision:, by:)
      new(bid_revision, by).call!
    end

    def initialize(bid_revision, by)
      @revision = bid_revision
      @by = by
    end

    def call!
      @revision.with_lock(requires_new: true) { perform_locked! }
    end

    private

    def perform_locked!
      raise Bids::FrozenError, "already frozen" if @revision.frozen?
      raise ArgumentError, "only draft revisions can be frozen" unless @revision.draft?

      BidRevision.transaction do
        @revision.recalculate! if @revision.bid_summary.nil?
        @revision.update!(status: "submitted", frozen_at: Time.current)
        AuditEvent.record!(
          action: "bid_revision.frozen",
          auditable: @revision,
          payload: { revision_number: @revision.revision_number },
          user: @by
        )
      end

      @revision
    end
  end
end
