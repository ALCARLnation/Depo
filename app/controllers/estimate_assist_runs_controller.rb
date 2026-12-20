# frozen_string_literal: true

class EstimateAssistRunsController < ApplicationController
  before_action :require_estimator!, only: %i[ create dismiss apply_suggestion ]
  before_action :set_bid_context, only: %i[ index create sample_rate_sheet ]
  before_action :set_run, only: %i[ show dismiss apply_suggestion ]

  def index
    @runs = @revision.estimate_assist_runs.order(created_at: :desc)
  end

  def sample_rate_sheet
    path = Rails.root.join("spec/fixtures/files/demo_rate_sheet.csv")
    send_file path,
              filename: "demo_rate_sheet.csv",
              type: "text/csv",
              disposition: "attachment"
  end

  def show
    @direct_items = @revision.bid_items.select(&:direct?)
  end

  def create
    run = EstimateAssistRun.create!(
      tenant: Current.tenant,
      bid_revision: @revision,
      requested_by: Current.user,
      run_type: params.require(:run_type),
      input: parse_input,
      status: "pending"
    )
    # Solid Queue job path; perform_now keeps UI synchronous in all envs.
    EstimateAssistRunJob.perform_now(run.id, tenant_id: run.tenant_id)
    run.reload
    redirect_to estimate_assist_run_path(run), notice: "Assist run #{run.run_type} → #{run.status}."
  rescue StandardError => e
    redirect_back fallback_location: bid_bid_revision_estimate_assist_runs_path(@bid, @revision), alert: e.message
  end

  def dismiss
    @run.dismiss!(by: Current.user)
    redirect_to estimate_assist_run_path(@run), notice: "Suggestions dismissed."
  end

  def apply_suggestion
    index = params.require(:suggestion_index)

    case @run.run_type
    when "proposal_prose"
      EstimateAssist::ApplyProse.call!(run: @run, suggestion_index: index, by: Current.user)
      redirect_to estimate_assist_run_path(@run),
                  notice: "Prose applied to bid summary — it will prefill Generate Proposal."
    when "outlier_scan"
      item = EstimateAssist::ApplyOutlier.call!(run: @run, suggestion_index: index, by: Current.user)
      redirect_to estimate_assist_run_path(@run),
                  notice: "Inserted #{item.owner_item_no} — #{item.description}. Grid recalculated."
    else
      item = EstimateAssist::ApplySimilar.call!(
        run: @run,
        suggestion_index: index,
        bid_item_id: params[:bid_item_id].presence,
        by: Current.user
      )
      redirect_to estimate_assist_run_path(@run),
                  notice: "Applied suggestion onto item #{item.owner_item_no} — grid recalculated."
    end
  rescue StandardError => e
    redirect_to estimate_assist_run_path(@run), alert: e.message
  end


  private

  def set_bid_context
    @bid = Bid.find(params[:bid_id])
    @revision = @bid.bid_revisions.find(params[:bid_revision_id])
  end

  def set_run
    @run = EstimateAssistRun.find(params[:id])
    @revision = @run.bid_revision
    @bid = @revision.bid
  end

  def parse_input
    raw = params[:input].presence || {}
    raw = raw.to_unsafe_h if raw.respond_to?(:to_unsafe_h)
    raw = raw.to_h
    if params[:csv].present?
      raw["csv"] = params[:csv].respond_to?(:read) ? params[:csv].read : params[:csv].to_s
    end
    raw["query"] = params[:query] if params[:query].present?
    raw
  end
end
