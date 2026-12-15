# frozen_string_literal: true

class Activity < ApplicationRecord
  include TenantScoped

  CALC_MODES = %w[production fixed_hours direct_qty].freeze

  belongs_to :bid_item
  has_many :activity_resources, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :activity

  validates :description, :unit, presence: true
  validates :calc_mode, inclusion: { in: CALC_MODES }
  validates :qty, presence: true

  def bid_revision
    bid_item.bid_revision
  end
end
