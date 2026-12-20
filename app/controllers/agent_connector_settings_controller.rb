# frozen_string_literal: true

class AgentConnectorSettingsController < ApplicationController
  include MfaRequired

  before_action :require_admin!
  before_action :require_mfa_for_sensitive_agent_actions!, only: %i[ enable create_token ]

  def show
    @tenant = Current.tenant
    @tokens = @tenant.agent_tokens.order(created_at: :desc)
    @mfa_ready = mfa_verified_recently?
  end

  def enable
    Current.tenant.enable_agent_connector!
    AuditEvent.record!(action: "agent_connector.enabled", auditable: Current.tenant)
    redirect_to agent_connector_settings_path, notice: "Agent connector enabled."
  end

  def disable
    # Kill Switch stays MFA-free so admins can always cut access.
    Current.tenant.disable_agent_connector!
    AuditEvent.record!(action: "agent_connector.kill_switch", auditable: Current.tenant)
    redirect_to agent_connector_settings_path, notice: "Kill Switch engaged — connector disabled and tokens revoked."
  end

  def create_token
    scopes = Array(params[:scopes]).map(&:to_s).reject(&:blank?)
    scopes = AgentToken::ALLOWED_SCOPES if scopes.empty?
    token, raw = AgentToken.mint!(
      name: params.require(:name),
      scopes: scopes,
      created_by_user: Current.user
    )
    AuditEvent.record!(action: "agent_token.minted", auditable: token, payload: { scopes: scopes })
    redirect_to agent_connector_settings_path, notice: "Token minted. Copy now (shown once): #{raw}"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to agent_connector_settings_path, alert: e.record.errors.full_messages.to_sentence
  end

  def revoke_token
    token = Current.tenant.agent_tokens.find(EstimateInput.id(params[:id]))
    token.revoke!
    AuditEvent.record!(action: "agent_token.revoked", auditable: token)
    redirect_to agent_connector_settings_path, notice: "Token revoked."
  rescue ArgumentError
    head :not_found
  end
end
