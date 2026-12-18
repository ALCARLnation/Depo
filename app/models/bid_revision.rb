# frozen_string_literal: true

class BidRevision < ApplicationRecord
  include TenantScoped
  include EstimateValues

  estimate_values :markup_pct, :profit_pct, :tax_pct

  STATUSES = %w[draft submitted awarded archived].freeze
  SPREAD_METHODS = %w[pro_rata_cost pro_rata_labor custom_pct lump].freeze

  belongs_to :bid
  belongs_to :kit_revision, optional: true
  has_many :bid_items, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :bid_revision
  has_many :spread_allocations, dependent: :destroy
  has_one :bid_summary, dependent: :destroy
  has_many :quotes, dependent: :destroy
  has_many :quote_packages, dependent: :destroy
  has_many :proposal_artifacts, dependent: :destroy
  has_many :estimate_assist_runs, dependent: :destroy
  has_many :kit_upgrade_offers, dependent: :destroy

  validates :revision_number, presence: true, uniqueness: { scope: :bid_id }
  validates :status, inclusion: { in: STATUSES }
  validates :spread_method, inclusion: { in: SPREAD_METHODS }
  validates :markup_pct, presence: true

  scope :drafts, -> { where(status: "draft") }

  def draft?
    status == "draft"
  end

  def frozen?
    frozen_at.present?
  end

  def recalculate!
    raise Bids::FrozenError, "cannot recalculate frozen revision" if frozen?

    with_lock do
      raise Bids::FrozenError, "cannot recalculate frozen revision" if frozen?

      Calc::Engine.recalculate!(self).tap { touch }
    end
  end

  def grid_version
    updated_at.utc.iso8601(6)
  end

  def freeze!(by:)
    Bids::Freezer.call!(bid_revision: self, by: by)
  end
end
