# frozen_string_literal: true

class EstimateAssistRun < ApplicationRecord
  include TenantScoped

  RUN_TYPES = %w[outlier_scan draft_from_similar quote_parse proposal_prose].freeze
  STATUSES = %w[pending running completed failed dismissed].freeze

  belongs_to :bid_revision
  belongs_to :requested_by, class_name: "User"

  validates :run_type, inclusion: { in: RUN_TYPES }
  validates :status, inclusion: { in: STATUSES }

  scope :open_for_review, -> { where(status: "completed") }

  def pending? = status == "pending"
  def running? = status == "running"
  def completed? = status == "completed"
  def failed? = status == "failed"
  def dismissed? = status == "dismissed"

  def enqueue!
    EstimateAssistRunJob.perform_later(id, tenant_id: tenant_id)
  end

  def perform!
    update!(status: "running", started_at: Time.current, error_message: nil)
    suggestions = EstimateAssist::Runner.execute(self)
    update!(
      status: "completed",
      suggestions: suggestions,
      completed_at: Time.current
    )
    AuditEvent.record!(
      action: "estimate_assist_run.completed",
      auditable: self,
      payload: { run_type: run_type, suggestion_count: suggestions.size }
    )
    self
  rescue StandardError => e
    record_failure!(e)
    raise
  end

  def record_failure!(e)
    update!(status: "failed", error_message: e.message, completed_at: Time.current)
    AuditEvent.record!(
      action: "estimate_assist_run.failed",
      auditable: self,
      payload: { run_type: run_type, error: e.message }
    )
  end

  def with_review_lock(by:)
    raise ActiveRecord::RecordNotFound unless Current.tenant&.id == tenant_id && by.tenant_id == tenant_id
    raise ArgumentError, "Estimator access required" unless by.estimate_writer?

    revision = BidRevision.find(bid_revision_id)
    revision.with_lock do
      lock!
      raise ArgumentError, "run must be completed" unless completed?
      yield revision
    end
  end

  def dismiss!(by:)
    with_review_lock(by: by) do
      update!(status: "dismissed")
      AuditEvent.record!(
        action: "estimate_assist_run.dismissed",
        auditable: self,
        user: by,
        payload: { run_type: run_type }
      )
    end
    self
  end
end
