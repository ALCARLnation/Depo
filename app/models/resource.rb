# frozen_string_literal: true

class Resource < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :base_rate, :operating_rate, :ownership_rate, :standby_rate

  RESOURCE_CLASSES = %w[labor equipment material subcontract trucking other].freeze

  belongs_to :kit_revision
  belongs_to :burden_table, optional: true
  has_many :crew_members, dependent: :restrict_with_exception

  validates :code, presence: true, uniqueness: { scope: :kit_revision_id }
  validates :description, presence: true
  validates :resource_class, inclusion: { in: RESOURCE_CLASSES }
  validates :unit, presence: true
  validates :base_rate, :operating_rate, :ownership_rate, :standby_rate, presence: true
end
