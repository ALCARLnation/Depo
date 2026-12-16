# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Agent connector MFA gate", type: :request do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }

  before { sign_in_as(admin) }

  def otp_for(user)
    ROTP::TOTP.new(user.otp_secret).now
  end

  it "blocks enable until MFA is enrolled and confirmed" do
    post enable_agent_connector_settings_path
    expect(response).to redirect_to(new_mfa_enrollment_path)
    expect(tenant.reload.agent_connector_enabled).to eq(false)

    get new_mfa_enrollment_path
    expect(response).to have_http_status(:ok)
    admin.reload
    expect(admin.otp_secret).to be_present

    post mfa_enrollment_path, params: { otp_code: otp_for(admin) }
    expect(response).to redirect_to(agent_connector_settings_path)
    expect(admin.reload).to be_otp_enabled

    post enable_agent_connector_settings_path
    expect(response).to redirect_to(agent_connector_settings_path)
    follow_redirect!
    expect(response.body).to match(/enabled/i)
    expect(tenant.reload.agent_connector_enabled).to eq(true)
  end

  it "allows Kill Switch without MFA" do
    as_tenant(tenant) { tenant.enable_agent_connector! }
    post disable_agent_connector_settings_path
    expect(response).to redirect_to(agent_connector_settings_path)
    expect(tenant.reload.agent_connector_enabled).to eq(false)
  end

  it "requires a fresh MFA challenge after enrollment session expires" do
    as_tenant(tenant) do
      admin.ensure_otp_secret!
      admin.enable_otp!
    end

    post enable_agent_connector_settings_path
    expect(response).to redirect_to(new_mfa_challenge_path)

    post mfa_challenge_path, params: { otp_code: otp_for(admin.reload) }
    expect(response).to redirect_to(agent_connector_settings_path)

    post enable_agent_connector_settings_path
    expect(tenant.reload.agent_connector_enabled).to eq(true)
  end
end
