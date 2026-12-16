# frozen_string_literal: true

class BidsController < ApplicationController
  before_action :require_estimator!, only: %i[ new create ]

  def index
    @bids = Bid.includes(bid_revisions: :bid_summary).order(updated_at: :desc)
  end

  def show
    @bid = Bid.find(params[:id])
    @revision = @bid.bid_revisions.order(revision_number: :desc).first
  end

  def new
    @bid = Bid.new
    @kits = KitRevision.published.order(version: :desc)
  end

  def create
    kit = KitRevision.published.find(params.require(:bid)[:kit_revision_id])
    @bid = Bids::Creator.call!(
      tenant: Current.tenant,
      name: params.require(:bid)[:name],
      project_code: params.dig(:bid, :project_code),
      kit_revision: kit,
      markup_pct: params.dig(:bid, :markup_pct).presence || "0.1000"
    )
    redirect_to bid_bid_revision_path(@bid, @bid.bid_revisions.first), notice: "Bid created."
  rescue StandardError => e
    @bid = Bid.new(name: params.dig(:bid, :name), project_code: params.dig(:bid, :project_code))
    @kits = KitRevision.published.order(version: :desc)
    flash.now[:alert] = e.message
    render :new, status: :unprocessable_entity
  end

  private

  def require_estimator!
    return if Current.user&.admin? || Current.user&.estimator?

    redirect_to root_path, alert: "Estimator access required."
  end
end
