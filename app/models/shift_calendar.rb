# frozen_string_literal: true

class ShiftCalendar < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :default_shift_hrs, positive: true
  estimate_values :st_hrs_per_shift, :ot_hrs_per_shift

  belongs_to :kit_revision
  has_many :crews, foreign_key: :default_shift_calendar_id, inverse_of: :default_shift_calendar, dependent: :nullify

  validates :code, presence: true, uniqueness: { scope: :kit_revision_id }
  validates :default_shift_hrs, :st_hrs_per_shift, :ot_hrs_per_shift, :days_per_week, presence: true
end
