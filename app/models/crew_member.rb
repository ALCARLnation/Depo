# frozen_string_literal: true

class CrewMember < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :qty, positive: true
  estimate_values :utilization_factor

  belongs_to :crew
  belongs_to :resource

  validates :qty, :utilization_factor, presence: true
end
