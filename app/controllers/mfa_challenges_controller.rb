# frozen_string_literal: true

class MfaChallengesController < ApplicationController
  include MfaRequired

  before_action :require_admin!

  def new
    unless Current.user.otp_enabled?
      redirect_to new_mfa_enrollment_path, alert: "Enroll in MFA first."
      return
    end

    @return_to = session[:mfa_return_to].presence || agent_connector_settings_path
  end

  def create
    unless Current.user.otp_enabled? && Current.user.verify_otp(params[:otp_code])
      redirect_to new_mfa_challenge_path, alert: "Invalid authenticator code."
      return
    end

    mark_mfa_verified!
    dest = session.delete(:mfa_return_to).presence || agent_connector_settings_path
    session.delete(:mfa_return_method)
    session.delete(:mfa_return_params)
    redirect_to dest, notice: "MFA confirmed. Retry the action if it was a form submit."
  end
end
