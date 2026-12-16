# frozen_string_literal: true

require "rails_helper"

RSpec.describe User, "OTP" do
  it "enrolls, verifies, and disables TOTP" do
    tenant = create_tenant!
    user = create_user!(tenant: tenant, role: "admin")

    secret = user.ensure_otp_secret!
    expect(secret).to be_present
    expect(user.otp_provisioning_uri).to include("otpauth://")
    expect(user.verify_otp(ROTP::TOTP.new(secret).now)).to eq(true)

    user.enable_otp!
    expect(user).to be_otp_enabled

    user.disable_otp!
    expect(user).not_to be_otp_enabled
    expect(user.otp_secret).to be_nil
  end
end
