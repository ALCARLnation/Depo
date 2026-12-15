# frozen_string_literal: true

class QuotePackage < ApplicationRecord
  include TenantScoped

  belongs_to :bid_revision
  has_many :quotes, dependent: :destroy, inverse_of: :quote_package

  validates :name, presence: true
end
