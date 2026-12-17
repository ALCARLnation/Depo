# frozen_string_literal: true

require "digest"
require "securerandom"

class AgentToken < ApplicationRecord
  include TenantScoped

  ALLOWED_SCOPES = %w[
    read:bids
    read:kit
    propose:kit
    propose:assist
    propose:workspace
  ].freeze

  belongs_to :created_by_user, class_name: "User"

  validates :name, presence: true
  validates :token_digest, presence: true, uniqueness: true
  validates :token_prefix, presence: true
  validate :scopes_are_allowed

  scope :active, -> { where(revoked_at: nil) }

  def self.mint!(name:, scopes:, created_by_user:)
    raw = "le_#{SecureRandom.hex(24)}"
    token = create!(
      name: name,
      scopes: Array(scopes),
      created_by_user: created_by_user,
      token_prefix: raw[0, 11],
      token_digest: digest(raw),
      tenant: created_by_user.tenant
    )
    [ token, raw ]
  end

  def self.authenticate(raw_token)
    # Digest lookup must bypass tenant default_scope — caller has no Current.tenant yet.
    token = unscoped.find_by(token_digest: digest(raw_token))
    return if token.nil? || token.revoked?

    issuer = token.created_by_user
    token if issuer.tenant_id == token.tenant_id && issuer.can_manage_agent_connector?
  end

  def self.digest(raw)
    Digest::SHA256.hexdigest(raw.to_s)
  end

  def revoked?
    revoked_at.present?
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  def touch_last_used!
    update_column(:last_used_at, Time.current)
  end

  def allows?(scope)
    scopes.include?(scope.to_s)
  end

  private

  def scopes_are_allowed
    unknown = Array(scopes) - ALLOWED_SCOPES
    errors.add(:scopes, "contains unknown scopes: #{unknown.join(', ')}") if unknown.any?
  end
end
