# frozen_string_literal: true

class ActivityResource < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :qty, positive: true
  estimate_values :qty_per_unit, :utilization_factor, :waste_pct, :base_rate, :operating_rate, :ownership_rate, :standby_rate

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
