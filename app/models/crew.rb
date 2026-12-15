# frozen_string_literal: true

class Crew < ApplicationRecord
  include TenantScoped

  belongs_to :kit_revision
  belongs_to :default_shift_calendar, class_name: "ShiftCalendar", optional: true
  has_many :crew_members, dependent: :destroy

  validates :code, presence: true, uniqueness: { scope: :kit_revision_id }
  validates :description, presence: true
end
