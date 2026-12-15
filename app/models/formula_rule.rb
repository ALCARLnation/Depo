# frozen_string_literal: true

class FormulaRule < ApplicationRecord
  include TenantScoped

  RULE_TYPES = %w[markup escalation bond sales_tax other].freeze

  belongs_to :kit_revision

  validates :code, presence: true, uniqueness: { scope: :kit_revision_id }
  validates :rule_type, inclusion: { in: RULE_TYPES }
  validates :expression, presence: true
  validate :expression_has_no_eval_markers

  private

  def expression_has_no_eval_markers
    return if expression.blank?
    return unless expression.match?(/\beval\b|instance_eval|class_eval|module_eval/i)

    errors.add(:expression, "must not contain eval-style constructs")
  end
end
