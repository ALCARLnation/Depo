# frozen_string_literal: true

class Bid < ApplicationRecord
  include TenantScoped

  has_many :bid_revisions, dependent: :destroy

  validates :name, presence: true
  validates :status, inclusion: { in: %w[open awarded archived] }
end
