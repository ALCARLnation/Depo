# frozen_string_literal: true

class BidItem < ApplicationRecord
  include TenantScoped

  ITEM_TYPES = %w[direct indirect alternate].freeze

  belongs_to :bid_revision
  has_many :activities, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :bid_item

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
