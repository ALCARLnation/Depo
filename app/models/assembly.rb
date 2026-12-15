# frozen_string_literal: true

class Assembly < ApplicationRecord
  include TenantScoped

  belongs_to :kit_revision

  validates :code, presence: true, uniqueness: { scope: :kit_revision_id }
  validates :description, presence: true
  validates :structure, presence: true
end
