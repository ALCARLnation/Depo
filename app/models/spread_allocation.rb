# frozen_string_literal: true

class SpreadAllocation < ApplicationRecord
  include TenantScoped

  belongs_to :bid_revision
  belongs_to :source_bid_item, class_name: "BidItem"

  validates :method, :amount, presence: true
end
