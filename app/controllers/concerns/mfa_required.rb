# frozen_string_literal: true

module MfaRequired
  extend ActiveSupport::Concern

  MFA_TTL = 10.minutes

  private

  def mfa_verified_recently?
    ts = session[:mfa_verified_at]
    return false if ts.blank?

    Time.zone.parse(ts.to_s) >= MFA_TTL.ago
  rescue ArgumentError, TypeError
    false
  end

  def mark_mfa_verified!
    session[:mfa_verified_at] = Time.current.iso8601
  end

  def clear_mfa_verified!
    session.delete(:mfa_verified_at)
  end

  def require_mfa_for_sensitive_agent_actions!
    user = Current.user
    return if user.blank?

    unless user.otp_enabled?
      redirect_to new_mfa_enrollment_path,
                  alert: "Enable MFA before enabling the agent connector or minting tokens."
      return
    end

    return if mfa_verified_recently?

    session[:mfa_return_to] = agent_connector_settings_path
    redirect_to new_mfa_challenge_path, alert: "Confirm MFA to continue."
  end
end
