# frozen_string_literal: true

class Quote < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :amount

  STATUSES = %w[invited received awarded rejected].freeze

  belongs_to :bid_revision
  belongs_to :quote_package, optional: true
  has_one_attached :pdf_attachment

  validates :vendor_name, :amount, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :decision_reason_required_when_rejecting_lower

  scope :awarded, -> { where(status: "awarded") }
  scope :received, -> { where(status: "received") }
  scope :expired, -> {
    where.not(valid_until: nil).where("valid_until < ?", Date.current)
      .where(status: %w[received invited])
  }

  def expired?
    valid_until.present? && valid_until < Date.current && status.in?(%w[received invited])
  end

  def award!(replace_self_perform: false, decision_reason: nil)
    Quotes::Award.call!(
      quote: self,
      replace_self_perform: replace_self_perform,
      decision_reason: decision_reason
    )
  end


  def reject!(reason:)
    update!(status: "rejected", decision_reason: reason, replaces_self_perform: false)
    AuditEvent.record!(action: "quote.rejected", auditable: self, payload: { reason: reason })
    self
  end

  private

  def decision_reason_required_when_rejecting_lower
    return unless status == "rejected"
    return if decision_reason.present?

    errors.add(:decision_reason, "is required when rejecting a quote")
  end
end
