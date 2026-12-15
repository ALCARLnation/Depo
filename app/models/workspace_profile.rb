# frozen_string_literal: true

class WorkspaceProfile < ApplicationRecord
  include TenantScoped

  SCOPES = %w[company division user].freeze

  ALLOWED_SETTING_KEYS = %w[
    grid_columns
    hidden_columns
    conditional_highlights
    saved_views
    hotkeys
  ].freeze

  belongs_to :user, optional: true

  validates :scope, presence: true, inclusion: { in: SCOPES }
  validate :settings_shape
  validate :scope_identity


  def self.resolved_for(user:, division_key: nil)
    WorkspaceProfiles::Resolver.call(tenant: Current.tenant || user.tenant, user: user, division_key: division_key)
  end

  private

  def settings_shape
    if settings.nil?
      errors.add(:settings, "must be a JSON object")
      return
    end
    unless settings.is_a?(Hash)
      errors.add(:settings, "must be a JSON object")
      return
    end

    unknown = settings.keys.map(&:to_s) - ALLOWED_SETTING_KEYS
    errors.add(:settings, "contains unknown keys: #{unknown.join(', ')}") if unknown.any?
  end


  def scope_identity
    case scope
    when "company"
      errors.add(:user_id, "must be blank for company scope") if user_id.present?
      errors.add(:division_key, "must be blank for company scope") if division_key.present?
    when "division"
      errors.add(:division_key, "is required for division scope") if division_key.blank?
      errors.add(:user_id, "must be blank for division scope") if user_id.present?
    when "user"
      errors.add(:user_id, "is required for user scope") if user_id.blank?
    end
  end
end
