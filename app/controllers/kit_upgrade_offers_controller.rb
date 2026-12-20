# frozen_string_literal: true

class KitUpgradeOffersController < ApplicationController
  before_action :require_estimator!, only: %i[ accept decline ]
  before_action :set_bid_context, only: %i[ create ]
  before_action :set_offer, only: %i[ show accept decline ]
  before_action :require_admin!, only: %i[ create ]

  def show
  end

  def create
    write_draft do
      offer = Bids::KitUpgrade.offer!(bid_revision: @revision, by: Current.user)
      redirect_to kit_upgrade_offer_path(offer), notice: "Kit upgrade offered — review dollar impact per item."
    end
  rescue StandardError => e
    redirect_to bid_bid_revision_path(@bid, @revision), alert: e.message
  end

  def accept
    write_draft do
      @offer.lock!
      Bids::KitUpgrade.accept!(offer: @offer, by: Current.user)
      redirect_to bid_bid_revision_path(@bid, @revision), notice: "Pinned kit upgraded to v#{@offer.to_kit_revision.version}; bid recalculated."
    end
  rescue StandardError => e
    redirect_to kit_upgrade_offer_path(@offer), alert: e.message
  end

  def decline
    write_draft do
      @offer.lock!
      Bids::KitUpgrade.decline!(offer: @offer, by: Current.user)
      redirect_to bid_bid_revision_path(@bid, @revision), notice: "Kit upgrade declined — revision stays on v#{@offer.from_kit_revision.version}."
    end
  rescue StandardError => e
    redirect_to kit_upgrade_offer_path(@offer), alert: e.message
  end

  private

  def set_bid_context
    @bid = Bid.find(params[:bid_id])
    @revision = @bid.bid_revisions.find(params[:bid_revision_id])
  end

  def set_offer
    @offer = KitUpgradeOffer.find(params[:id])
    @revision = @offer.bid_revision
    @bid = @revision.bid
  end
end
