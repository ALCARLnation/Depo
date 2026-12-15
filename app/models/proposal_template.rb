# frozen_string_literal: true

class ProposalTemplate < ApplicationRecord
  include TenantScoped

  belongs_to :kit_revision

  validates :code, presence: true, uniqueness: { scope: :kit_revision_id }
  validates :name, presence: true
  validates :template_version, presence: true
  validates :body_html, presence: true
end
