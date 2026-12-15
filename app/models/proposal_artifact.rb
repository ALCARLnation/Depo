# frozen_string_literal: true

class ProposalArtifact < ApplicationRecord
  include TenantScoped

  belongs_to :bid_revision
  belongs_to :proposal_template
  has_one_attached :pdf

  validates :template_version, :rendered_html, :generated_at, presence: true
  validates :data_snapshot, presence: true
end
