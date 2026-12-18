# frozen_string_literal: true

class Activity < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :qty, :production_rate, positive: true
  estimate_values :duration_hours, :materials_lump, :fleet_qty

  CALC_MODES = %w[production fixed_hours direct_qty].freeze

  belongs_to :bid_item
  has_many :activity_resources, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :activity

  validates :production_rate, presence: true, if: -> { calc_mode == "production" }
  validates :description, :unit, presence: true
  validates :calc_mode, inclusion: { in: CALC_MODES }
  validates :qty, presence: true

  def bid_revision
    bid_item.bid_revision
  end
end
