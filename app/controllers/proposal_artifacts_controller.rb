# frozen_string_literal: true

class ProposalArtifactsController < ApplicationController
  before_action :set_bid_and_revision
  before_action :require_estimator!, only: %i[ new create ]

  def index
    @artifacts = @revision.proposal_artifacts.order(generated_at: :desc)
  end

  def show
    @artifact = @revision.proposal_artifacts.find(params[:id])
  end

  def new
    @templates = available_templates
    summary = @revision.bid_summary
    @inclusions = summary&.proposal_inclusions.to_s
    @exclusions = summary&.proposal_exclusions.to_s
    @clarifications = summary&.proposal_clarifications.to_s
  end

  def create
    template = available_templates.find(params.require(:proposal_template_id))
    @inclusions = params[:inclusions].to_s
    @exclusions = params[:exclusions].to_s
    @clarifications = params[:clarifications].to_s
    inclusions = @inclusions
    if @clarifications.present?
      inclusions = [ @inclusions, "Clarifications:\n#{@clarifications}" ].reject(&:blank?).join("\n\n")
    end
    artifact = Proposals::Generator.call!(
      bid_revision: @revision,
      proposal_template: template,
      inclusions: inclusions,
      exclusions: @exclusions
    )
    redirect_to bid_bid_revision_proposal_artifact_path(@bid, @revision, artifact), notice: "Proposal generated."
  rescue StandardError => e
    @templates = available_templates
    flash.now[:alert] = e.message
    render :new, status: :unprocessable_entity
  end

  def download
    @artifact = @revision.proposal_artifacts.find(params[:id])
    raise ActiveRecord::RecordNotFound unless @artifact.pdf.attached?

    send_data @artifact.pdf.download,
              filename: @artifact.pdf.filename.to_s,
              type: @artifact.pdf.content_type || "application/pdf",
              disposition: "attachment"
  end


  private

  def set_bid_and_revision
    @bid = Bid.find(params[:bid_id])
    @revision = @bid.bid_revisions.find(params[:bid_revision_id])
  end

  def available_templates
    @revision.kit_revision&.proposal_templates&.order(:code) || ProposalTemplate.none
  end

  def require_estimator!
    return if Current.user&.admin? || Current.user&.estimator?

    redirect_to root_path, alert: "Estimator access required."
  end
end
