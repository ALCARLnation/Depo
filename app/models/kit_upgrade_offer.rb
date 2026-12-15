# frozen_string_literal: true

class KitUpgradeOffer < ApplicationRecord
  include TenantScoped

  STATUSES = %w[pending accepted declined].freeze

  belongs_to :bid_revision
  belongs_to :from_kit_revision, class_name: "KitRevision"
  belongs_to :to_kit_revision, class_name: "KitRevision"
  belongs_to :offered_by, class_name: "User"
  belongs_to :resolved_by, class_name: "User", optional: true

  validates :status, inclusion: { in: STATUSES }
  validate :kits_must_differ
  validate :to_kit_must_be_published

  scope :pending, -> { where(status: "pending") }

  def pending? = status == "pending"
  def accepted? = status == "accepted"
  def declined? = status == "declined"

  def item_impacts
    Array(impact_preview["items"])
  end

  def total_direct_delta
    BigDecimal(impact_preview["total_direct_delta"].presence || "0")
  end

  def total_bid_delta
    BigDecimal(impact_preview["total_bid_delta"].presence || "0")
  end

  private

  def kits_must_differ
    return if from_kit_revision_id.blank? || to_kit_revision_id.blank?
    return if from_kit_revision_id != to_kit_revision_id

    errors.add(:to_kit_revision, "must differ from pinned kit")
  end

  def to_kit_must_be_published
    return if to_kit_revision.blank?
    return if to_kit_revision.published?

    errors.add(:to_kit_revision, "must be published")
  end
end
