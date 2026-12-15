# frozen_string_literal: true

class ActivityResource < ApplicationRecord
  include TenantScoped

  RESOURCE_CLASSES = %w[labor equipment material subcontract trucking other].freeze

  belongs_to :activity
  belongs_to :resource, optional: true

  validates :resource_code, :resource_class, presence: true
  validates :resource_class, inclusion: { in: RESOURCE_CLASSES }
  validates :qty, :utilization_factor, presence: true

  def labor?
    resource_class == "labor"
  end

  def equipment?
    resource_class == "equipment"
  end

  def material?
    resource_class == "material"
  end
end
