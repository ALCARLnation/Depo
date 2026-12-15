# frozen_string_literal: true

class KitChangeProposal < ApplicationRecord
  include TenantScoped

  STATUSES = %w[open approved rejected reverted].freeze
  AUTHOR_TYPES = %w[user ai_agent].freeze

  belongs_to :base_kit_revision, class_name: "KitRevision"
  belongs_to :resulting_kit_revision, class_name: "KitRevision", optional: true
  belongs_to :author_user, class_name: "User", optional: true
  belongs_to :reviewed_by, class_name: "User", optional: true

  validates :title, :rationale, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :author_type, inclusion: { in: AUTHOR_TYPES }
  validates :diff_set, presence: true
  validate :diff_set_ops_are_known
  validate :base_kit_must_be_published

  scope :open_proposals, -> { where(status: "open") }

  def open?
    status == "open"
  end

  def preview_rows
    Kits::DiffSet.preview(diff_set)
  end

  def approve!(by:)
    raise "not open" unless open?
    raise "unauthorized" unless by.can_approve_kit_changes?

    Kits::DiffSet::Applier.new(self, reviewer: by).approve!
  end

  def reject!(by:, reason: nil)
    raise "not open" unless open?
    raise "unauthorized" unless by.can_approve_kit_changes?

    update!(
      status: "rejected",
      reviewed_by: by,
      reviewed_at: Time.current
    )
    AuditEvent.record!(
      action: "kit_change_proposal.rejected",
      auditable: self,
      payload: { reason: reason }.compact
    )
    self
  end

  def revert!(by:)
    raise "can only revert approved proposals" unless status == "approved"
    raise "unauthorized" unless by.can_approve_kit_changes?
    raise "missing resulting revision" unless resulting_kit_revision

    Kits::DiffSet::Applier.new(self, reviewer: by).revert!
  end

  private

  def diff_set_ops_are_known
    Array(diff_set).each_with_index do |op, idx|
      unless op.is_a?(Hash) && Kits::DiffSet::OP_TYPES.include?(op["op"] || op[:op])
        errors.add(:diff_set, "op ##{idx} has unknown or missing type")
      end
    end
  end

  def base_kit_must_be_published
    return if base_kit_revision.blank?
    return if base_kit_revision.published?

    errors.add(:base_kit_revision, "must be published")
  end
end
