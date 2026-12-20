# frozen_string_literal: true

class QuotesController < ApplicationController
  rescue_from Bids::FrozenError, with: -> { head :locked }
  before_action :set_context
  before_action :require_estimator!, except: %i[ show download ]

  def new
    @quote = @package.quotes.new(bid_revision: @revision, status: "received")
  end

  def create
    return head :unprocessable_entity unless %w[invited received].include?(quote_params.fetch(:status, "received"))

    write_draft do
      @quote = @package.quotes.new(quote_params.merge(
        tenant: Current.tenant,
        bid_revision: @revision
      ))
      @quote.pdf_attachment.attach(params[:quote][:pdf_attachment]) if params.dig(:quote, :pdf_attachment).present?

      if @quote.save
        AuditEvent.record!(action: "quote.created", auditable: @quote)
        redirect_to bid_bid_revision_quote_package_path(@bid, @revision, @package), notice: "Quote saved."
      else
        flash.now[:alert] = @quote.errors.full_messages.to_sentence
        render :new, status: :unprocessable_entity
      end
    end
  end

  def show
    @quote = @package.quotes.find(params[:id])
  end

  def download
    @quote = @package.quotes.find(params[:id])
    raise ActiveRecord::RecordNotFound unless @quote.pdf_attachment.attached?

    send_data @quote.pdf_attachment.download,
              filename: @quote.pdf_attachment.filename.to_s,
              type: @quote.pdf_attachment.content_type || "application/pdf",
              disposition: "attachment"
  end

  def award
    write_draft do
      @quote = @package.quotes.find(params[:id])
      @quote.award!(
        replace_self_perform: params[:replace_self_perform],
        decision_reason: params[:decision_reason]
      )
      notice = "Quote awarded#{' (replaces self-perform)' if @quote.replaces_self_perform?}."
      notice += " Lower quotes rejected with decision reason." if params[:decision_reason].present?
      redirect_to bid_bid_revision_quote_package_path(@bid, @revision, @package), notice: notice
    end
  rescue StandardError => e
    redirect_to bid_bid_revision_quote_package_path(@bid, @revision, @package), alert: e.message
  end

  def reject
    write_draft do
      @quote = @package.quotes.find(params[:id])
      @quote.reject!(reason: params.require(:decision_reason))
      redirect_to bid_bid_revision_quote_package_path(@bid, @revision, @package), notice: "Quote rejected."
    end
  rescue StandardError => e
    redirect_to bid_bid_revision_quote_package_path(@bid, @revision, @package), alert: e.message
  end

  private

  def set_context
    @bid = Bid.find(params[:bid_id])
    @revision = @bid.bid_revisions.find(params[:bid_revision_id])
    @package = @revision.quote_packages.find(params[:quote_package_id])
  end

  def quote_params
    params.require(:quote).permit(
      :vendor_name, :amount, :status, :notes, :decision_reason, :replaces_self_perform, :valid_until,
      scope_links: []
    )
  end
end
