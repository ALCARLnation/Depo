# frozen_string_literal: true

class User < ApplicationRecord
  ROLES = %w[owner admin estimator viewer].freeze
  OTP_ISSUER = "LivingEstimate"

  has_secure_password
  belongs_to :tenant
  has_many :sessions, dependent: :destroy
  has_many :created_agent_tokens, class_name: "AgentToken", foreign_key: :created_by_user_id, inverse_of: :created_by_user, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: { scope: :tenant_id }
  validates :role, presence: true, inclusion: { in: ROLES }

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  scope :admins, -> { where(role: %w[owner admin]) }

  def estimate_writer? = admin? || estimator?
  def owner? = role == "owner"
  def admin? = role.in?(%w[owner admin])
  def estimator? = role == "estimator"
  def viewer? = role == "viewer"

  def can_manage_agent_connector?
    admin?
  end

  def can_approve_kit_changes?
    admin?
  end

  def otp_enabled?
    otp_enabled_at.present? && otp_secret.present?
  end

  def ensure_otp_secret!
    return otp_secret if otp_secret.present?

    update!(otp_secret: ROTP::Base32.random)
    otp_secret
  end

  def otp_provisioning_uri
    return nil if otp_secret.blank?

    ROTP::TOTP.new(otp_secret, issuer: OTP_ISSUER).provisioning_uri(email_address)
  end

  def verify_otp(code)
    return false if otp_secret.blank? || code.blank?

    ROTP::TOTP.new(otp_secret).verify(code.to_s.strip, drift_behind: 15, drift_ahead: 15).present?
  end

  def enable_otp!
    raise ArgumentError, "otp secret missing" if otp_secret.blank?

    update!(otp_enabled_at: Time.current)
  end

  def disable_otp!
    update!(otp_secret: nil, otp_enabled_at: nil)
  end
end
