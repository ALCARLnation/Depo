# frozen_string_literal: true

class CrewMember < ApplicationRecord
  include TenantScoped

  belongs_to :crew
  belongs_to :resource

  validates :qty, :utilization_factor, presence: true
end
