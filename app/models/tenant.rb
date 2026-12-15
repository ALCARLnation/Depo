# frozen_string_literal: true

class Tenant < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :kit_revisions, dependent: :destroy
  has_many :kit_change_proposals, dependent: :destroy
  has_many :agent_tokens, dependent: :destroy
  has_many :audit_events, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true,
                   format: { with: /\A[a-z0-9\-]+\z/, message: "must be lowercase alphanumeric/hyphen" }
  validates :agent_connector_enabled, inclusion: { in: [ true, false ] }

  before_validation :normalize_slug

  def enable_agent_connector!
    update!(agent_connector_enabled: true)
  end

  def disable_agent_connector!
    transaction do
      update!(agent_connector_enabled: false)
      agent_tokens.active.find_each(&:revoke!)
    end
  end

  private

  def normalize_slug
    self.slug = slug.to_s.strip.downcase.presence
  end
end
