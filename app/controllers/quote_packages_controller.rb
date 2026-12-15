# frozen_string_literal: true

class QuotePackagesController < ApplicationController
  before_action :set_bid_and_revision
  before_action :require_estimator!, only: %i[ new create ]

  def index
    @packages = @revision.quote_packages.includes(:quotes).order(:name)
  end

  def show
    @package = @revision.quote_packages.find(params[:id])
  end

  def new
    @package = @revision.quote_packages.new
  end

  def create
    @package = @revision.quote_packages.new(package_params.merge(tenant: Current.tenant))
    if @package.save
      AuditEvent.record!(action: "quote_package.created", auditable: @package)
      redirect_to bid_bid_revision_quote_package_path(@bid, @revision, @package), notice: "Quote package created."
    else
      flash.now[:alert] = @package.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_bid_and_revision
    @bid = Bid.find(params[:bid_id])
    @revision = @bid.bid_revisions.find(params[:bid_revision_id])
  end

  def package_params
    params.require(:quote_package).permit(:name, :scope_description, :due_at)
  end

  def require_estimator!
    return if Current.user&.admin? || Current.user&.estimator?

    redirect_to root_path, alert: "Estimator access required."
  end
end
