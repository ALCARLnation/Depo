# frozen_string_literal: true

class BurdenTable < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :payroll_tax_pct, :workers_comp_pct, :union_fringe_per_hr, :ot_multiplier, :dt_multiplier

  belongs_to :kit_revision
  has_many :resources, dependent: :nullify

  validates :code, presence: true, uniqueness: { scope: :kit_revision_id }
  validates :payroll_tax_pct, :workers_comp_pct, :union_fringe_per_hr,
            :ot_multiplier, :dt_multiplier, presence: true
end
