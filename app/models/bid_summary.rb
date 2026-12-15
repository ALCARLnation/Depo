# frozen_string_literal: true

class BidSummary < ApplicationRecord
  include TenantScoped

  belongs_to :bid_revision

  validates :direct_cost, :indirect_cost, :markup_total, :bond_cost, :total_bid_price, presence: true
end
