# frozen_string_literal: true

class CostCode < ApplicationRecord
  include TenantScoped

  COST_CLASSES = %w[labor equipment material subcontract trucking other].freeze

  belongs_to :kit_revision

  validates :code, presence: true, uniqueness: { scope: :kit_revision_id }
  validates :description, presence: true
  validates :cost_class, inclusion: { in: COST_CLASSES }
end
