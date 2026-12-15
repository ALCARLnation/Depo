# frozen_string_literal: true

require "rails_helper"

RSpec.describe WorkspaceProfiles::CommandBar do
  it "maps hide-standby language to a hidden_columns patch" do
    result = described_class.call(command: "Hide standby rate columns")
    expect(result.patches.first["path"]).to eq("/hidden_columns")
    expect(result.patches.first["value"]).to include("standby_rate")
  end

  it "applies patches onto a user WorkspaceProfile via PatchApplier" do
    tenant = create_tenant!
    user = create_user!(tenant: tenant, role: "estimator")

    as_tenant(tenant) do
      profile = WorkspaceProfile.create!(tenant: tenant, scope: "user", user: user, settings: {})
      result = described_class.call(command: "Hide standby rate columns and map Ctrl+D to duplicate")
      WorkspaceProfiles::PatchApplier.call!(profile: profile, patches: result.patches)
      expect(profile.reload.settings["hidden_columns"]).to include("standby_rate")
      expect(profile.settings["hotkeys"]["ctrl+d"]).to eq("duplicate")
    end
  end

  it "resolves company → user inheritance" do
    tenant = create_tenant!
    user = create_user!(tenant: tenant, role: "estimator")

    as_tenant(tenant) do
      WorkspaceProfile.create!(
        tenant: tenant, scope: "company",
        settings: { "grid_columns" => %w[qty unit], "hidden_columns" => [] }
      )
      WorkspaceProfile.create!(
        tenant: tenant, scope: "user", user: user,
        settings: { "hidden_columns" => %w[standby_rate] }
      )
      resolved = WorkspaceProfiles::Resolver.call(tenant: tenant, user: user)
      expect(resolved["settings"]["grid_columns"]).to eq(%w[qty unit])
      expect(resolved["settings"]["hidden_columns"]).to eq(%w[standby_rate])
    end
  end
end
