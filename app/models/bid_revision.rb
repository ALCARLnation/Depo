# frozen_string_literal: true

class BidRevision < ApplicationRecord
  include TenantScoped

  STATUSES = %w[draft submitted awarded archived].freeze
  SPREAD_METHODS = %w[pro_rata_cost pro_rata_labor custom_pct lump].freeze

  belongs_to :bid
  belongs_to :kit_revision, optional: true
  has_many :bid_items, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :bid_revision
  has_many :spread_allocations, dependent: :destroy
  has_one :bid_summary, dependent: :destroy
  has_many :quotes, dependent: :destroy

  validates :revision_number, presence: true, uniqueness: { scope: :bid_id }
  validates :status, inclusion: { in: STATUSES }
  validates :spread_method, inclusion: { in: SPREAD_METHODS }
  validates :markup_pct, presence: true

  scope :drafts, -> { where(status: "draft") }

  def draft?
    status == "draft"
  end

  def recalculate!
    Calc::Engine.recalculate!(self)
  end
end
