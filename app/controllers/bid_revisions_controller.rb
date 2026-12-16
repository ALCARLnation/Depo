# frozen_string_literal: true

class BidRevisionsController < ApplicationController
  before_action :set_bid_and_revision
  before_action :require_estimator!, only: %i[ freeze import update_summary ]

  def show
    @grid_payload = Bids::GridSerializer.call(@revision)
  end

  def summary
    @revision.recalculate! unless @revision.frozen? || @revision.bid_summary
    @summary = @revision.bid_summary
    @spread_allocations = @revision.spread_allocations.includes(:source_bid_item).order(:id)
    @direct_items = @revision.bid_items.select(&:direct?)
  end

  def update_summary
    raise Bids::FrozenError, "revision is frozen" if @revision.frozen?

    @revision.recalculate! if @revision.bid_summary.nil?
    summary = @revision.bid_summary || @revision.create_bid_summary!(tenant: @revision.tenant)
    summary.update!(
      strategy_notes: params[:strategy_notes].to_s,
      unbalance_rationale: params[:unbalance_rationale].to_s
    )
    AuditEvent.record!(
      action: "bid_summary.notes_updated",
      auditable: summary,
      user: Current.user,
      payload: {
        strategy_notes_present: summary.strategy_notes.present?,
        unbalance_rationale_present: summary.unbalance_rationale.present?
      }
    )
    redirect_to summary_bid_bid_revision_path(@bid, @revision), notice: "Strategy notes saved."
  rescue Bids::FrozenError, ArgumentError => e
    redirect_to summary_bid_bid_revision_path(@bid, @revision), alert: e.message
  end

  def freeze
    @revision.freeze!(by: Current.user)
    if params[:then] == "proposal"
      redirect_to new_bid_bid_revision_proposal_artifact_path(@bid, @revision),
                  notice: "Revision frozen — generate the branded proposal."
    else
      redirect_to bid_bid_revision_path(@bid, @revision), notice: "Revision frozen (submitted)."
    end
  rescue Bids::FrozenError, ArgumentError => e
    redirect_to bid_bid_revision_path(@bid, @revision), alert: e.message
  end

  def export
    @revision.recalculate! unless @revision.frozen? || @revision.bid_summary
    csv = Bids::CsvExporter.call(@revision)
    AuditEvent.record!(
      action: "bid_revision.csv_exported",
      auditable: @revision,
      payload: { winning_budget: @revision.frozen? }
    )
    kind = @revision.frozen? ? "winning-budget" : "estimate"
    send_data csv,
              filename: "bid-#{@bid.id}-rev-#{@revision.revision_number}-#{kind}.csv",
              type: "text/csv"
  end

  def export_json
    @revision.recalculate! unless @revision.frozen? || @revision.bid_summary
    payload = Bids::JsonExporter.to_json(@revision)
    AuditEvent.record!(
      action: "bid_revision.json_exported",
      auditable: @revision,
      payload: { winning_budget: @revision.frozen? }
    )
    send_data payload,
              filename: "bid-#{@bid.id}-rev-#{@revision.revision_number}-budget.json",
              type: "application/json"
  end

  def sample_owner_items
    path = Rails.root.join("spec/fixtures/files/demo_owner_bid_items.csv")
    send_file path,
              filename: "demo_owner_bid_items.csv",
              type: "text/csv",
              disposition: "attachment"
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
