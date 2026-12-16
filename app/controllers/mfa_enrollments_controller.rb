# frozen_string_literal: true

class MfaEnrollmentsController < ApplicationController
  include MfaRequired

  before_action :require_admin!

  def new
    Current.user.ensure_otp_secret!
    @user = Current.user
    @provisioning_uri = @user.otp_provisioning_uri
  end

  def create
    user = Current.user
    user.ensure_otp_secret!
    unless user.verify_otp(params[:otp_code])
      redirect_to new_mfa_enrollment_path, alert: "Invalid authenticator code."
      return
    end

    user.enable_otp!
    mark_mfa_verified!
    AuditEvent.record!(action: "user.otp_enabled", auditable: user)
    redirect_to agent_connector_settings_path, notice: "MFA enabled for your admin account."
  end

  def destroy
    user = Current.user
    unless user.otp_enabled? && user.verify_otp(params[:otp_code])
      redirect_to agent_connector_settings_path, alert: "Valid MFA code required to disable."
      return
    end

    user.disable_otp!
    clear_mfa_verified!
    AuditEvent.record!(action: "user.otp_disabled", auditable: user)
    redirect_to agent_connector_settings_path, notice: "MFA disabled."
  end
end
