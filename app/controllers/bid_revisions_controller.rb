# frozen_string_literal: true

class BidRevisionsController < ApplicationController
  before_action :set_bid_and_revision
  before_action :require_estimator!, only: %i[ freeze import ]

  def show
    @grid_payload = Bids::GridSerializer.call(@revision)
  end

  def summary
    @revision.recalculate! unless @revision.frozen? || @revision.bid_summary
    @summary = @revision.bid_summary
  end

  def freeze
    @revision.freeze!(by: Current.user)
    redirect_to bid_bid_revision_path(@bid, @revision), notice: "Revision frozen (submitted)."
  rescue Bids::FrozenError, ArgumentError => e
    redirect_to bid_bid_revision_path(@bid, @revision), alert: e.message
  end

  def export
    csv = Bids::CsvExporter.call(@revision)
    AuditEvent.record!(action: "bid_revision.csv_exported", auditable: @revision)
    send_data csv,
              filename: "bid-#{@bid.id}-rev-#{@revision.revision_number}.csv",
              type: "text/csv"
  end

  def import
    raise Bids::FrozenError, "revision is frozen" if @revision.frozen?
    raise ArgumentError, "CSV file required" if params[:csv].blank?

    Bids::CsvImporter.call!(bid_revision: @revision, io: params[:csv].tempfile)
    redirect_to bid_bid_revision_path(@bid, @revision), notice: "Bid items imported."
  rescue Bids::FrozenError, ArgumentError => e
    redirect_to bid_bid_revision_path(@bid, @revision), alert: e.message
  end

  private

  def set_bid_and_revision
    @bid = Bid.find(params[:bid_id])
    @revision = @bid.bid_revisions.find(params[:id])
  end

  def require_estimator!
    return if Current.user&.admin? || Current.user&.estimator?

    redirect_to root_path, alert: "Estimator access required."
  end
end
