# frozen_string_literal: true

class KitChangeProposalsController < ApplicationController
  before_action :require_estimator!, only: %i[ new create ]
  before_action :set_proposal, only: %i[ show approve reject revert ]
  before_action :require_admin!, only: %i[ approve reject revert ]

  def index
    @proposals = KitChangeProposal.order(created_at: :desc)
  end

  def show
  end

  def new
    @proposal = KitChangeProposal.new
    @base_kit = KitRevision.published.order(version: :desc).first
  end

  def create
    base = KitRevision.published.find(EstimateInput.id(params.require(:kit_change_proposal)[:base_kit_revision_id]))
    ops = parse_ops(params.require(:kit_change_proposal)[:diff_set_json])

    @proposal = KitChangeProposal.new(
      base_kit_revision: base,
      title: params.require(:kit_change_proposal)[:title],
      rationale: params.require(:kit_change_proposal)[:rationale],
      evidence_refs: parse_json_array(params.dig(:kit_change_proposal, :evidence_refs_json)),
      diff_set: ops,
      author_type: "user",
      author_user: Current.user,
      tenant: Current.tenant
    )

    if @proposal.save
      AuditEvent.record!(action: "kit_change_proposal.opened", auditable: @proposal)
      redirect_to @proposal, notice: "Proposal opened for review."
    else
      @base_kit = base
      flash.now[:alert] = @proposal.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  rescue ArgumentError
    head :unprocessable_content
  end

  def approve
    # When the DiffSet form posts op_indices, honor the selection (empty => error).
    # Legacy/simple approve posts without op_indices => all ops.
    indices = Array(params[:op_indices]) if params.key?(:op_indices) || params.key?(:select_ops)
    @proposal.approve!(by: Current.user, op_indices: indices)
    @proposal.reload
    partial = Array(@proposal.evidence_refs).any? { |r| r.is_a?(Hash) && r["source"] == "partial_approve" }
    notice = if partial
      "Proposal partially approved (#{@proposal.diff_set.size} op(s)); new kit revision published."
    else
      "Proposal approved; new kit revision published."
    end
    redirect_to @proposal, notice: notice
  rescue StandardError => e
    redirect_to @proposal, alert: e.message
  end

  def reject
    @proposal.reject!(by: Current.user, reason: params[:reason])
    redirect_to @proposal, notice: "Proposal rejected."
  rescue StandardError => e
    redirect_to @proposal, alert: e.message
  end

  def revert
    @proposal.revert!(by: Current.user)
    redirect_to kit_change_proposals_path, notice: "Proposal reverted with inverse ops."
  rescue StandardError => e
    redirect_to @proposal, alert: e.message
  end

  private

  def set_proposal
    @proposal = KitChangeProposal.find(params[:id])
  end

  def parse_ops(json)
    JSON.parse(json.presence || "[]")
  rescue JSON::ParserError
    []
  end

  def parse_json_array(json)
    value = JSON.parse(json.presence || "[]")
    value.is_a?(Array) ? value : []
  rescue JSON::ParserError
    []
  end
end
