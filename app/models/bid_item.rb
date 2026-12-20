# frozen_string_literal: true

class BidItem < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :qty, positive: true
  estimate_values :lump_amount, :sold_unit_price

  ITEM_TYPES = %w[direct indirect alternate].freeze

  belongs_to :bid_revision
  has_many :activities, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :bid_item

  normalizes :owner_item_no, with: ->(value) { value.strip }
  validates :owner_item_no, uniqueness: { scope: :bid_revision_id }, if: :will_save_change_to_owner_item_no?
  validates :owner_item_no, :description, :unit, presence: true
  validates :item_type, inclusion: { in: ITEM_TYPES }
  validates :qty, presence: true

  def direct?
    item_type == "direct"
  end

  def indirect?
    item_type == "indirect"
  end
end
