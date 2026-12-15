# frozen_string_literal: true

# Minimal quote record for M2 schema lock; QuotePackage UX expands in Milestone 4.
class Quote < ApplicationRecord
  include TenantScoped

  STATUSES = %w[invited received awarded rejected].freeze

  belongs_to :bid_revision

  validates :vendor_name, :amount, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :decision_reason_required_when_rejecting_lower

  private

  def decision_reason_required_when_rejecting_lower
    return unless status == "rejected"
    return if decision_reason.present?

    # Required when rejecting a quote (esp. lower bidder) — enforce non-blank reason.
    errors.add(:decision_reason, "is required when rejecting a quote")
  end
end
