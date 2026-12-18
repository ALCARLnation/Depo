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

  def side_by_side_rows
    Kits::DiffSet.side_by_side(diff_set)
  end

  # Approve all ops, or a subset via op_indices (0-based). Skipped ops are recorded in
  # evidence_refs and removed from diff_set so revert matches what was published.
  def approve!(by:, op_indices: nil)
    with_lock(requires_new: true) do
      raise "unauthorized" unless by.tenant_id == tenant_id && Current.tenant&.id == tenant_id
      raise "not open" unless open?
      raise "unauthorized" unless by.can_approve_kit_changes?

      select_ops_for_approve!(op_indices) unless op_indices.nil?
      Kits::DiffSet::Applier.new(self, reviewer: by).approve!
    end
  end

  def reject!(by:, reason: nil)
    with_lock(requires_new: true) do
      raise "unauthorized" unless by.tenant_id == tenant_id && Current.tenant&.id == tenant_id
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
  end

  def revert!(by:)
    with_lock(requires_new: true) do
      raise "unauthorized" unless by.tenant_id == tenant_id && Current.tenant&.id == tenant_id
      raise "can only revert approved proposals" unless status == "approved"
      raise "unauthorized" unless by.can_approve_kit_changes?
      raise "missing resulting revision" unless resulting_kit_revision

      Kits::DiffSet::Applier.new(self, reviewer: by).revert!
    end
  end

  private

  def select_ops_for_approve!(op_indices)
    ops = Array(diff_set)
    indices = Array(op_indices).map do |index|
      raise ArgumentError, "invalid op index" unless index.to_s.match?(/\A(?:0|[1-9]\d{0,8})\z/)

      Integer(index.to_s, 10)
    end.uniq.sort
    raise ArgumentError, "select at least one op to approve" if indices.empty?
    raise ArgumentError, "invalid op index" if indices.any? { |i| i.negative? || i >= ops.size }
    return if indices.size == ops.size

    selected = indices.map { |i| ops[i] }
    skipped = ops.each_with_index.reject { |_op, i| indices.include?(i) }.map(&:first)
    refs = Array(evidence_refs).map { |r| r.is_a?(Hash) ? r.stringify_keys : r }
    refs << {
      "source" => "partial_approve",
      "skipped_ops" => skipped,
      "approved_indices" => indices
    }
    update!(diff_set: selected, evidence_refs: refs)
  end

  def diff_set_ops_are_known
    Array(diff_set).each_with_index do |op, idx|
      unless op.is_a?(Hash) && Kits::DiffSet::OP_TYPES.include?(op["op"] || op[:op])
        errors.add(:diff_set, "op ##{idx} has unknown or missing type")
        next
      end
      next unless op["op"] == "update_resource_rate"

      op.slice("base_rate", "ownership_rate", "operating_rate", "standby_rate").each do |key, value|
        EstimateInput.decimal(key, value)
      end
    rescue ArgumentError => e
      errors.add(:diff_set, e.message)
    end
  end

  def base_kit_must_be_published
    return if base_kit_revision.blank?
    return if base_kit_revision.published?

    errors.add(:base_kit_revision, "must be published")
  end
end
