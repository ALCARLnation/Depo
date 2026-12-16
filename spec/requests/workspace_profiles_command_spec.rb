# frozen_string_literal: true

require "rails_helper"

RSpec.describe "WorkspaceProfiles command bar", type: :request do
  let(:tenant) { create_tenant! }
  let(:user) { create_user!(tenant: tenant, role: "estimator") }

  before { sign_in_as(user) }

  it "previews a command without applying, then applies and supports undo" do
    as_tenant(tenant) do
      WorkspaceProfile.create!(tenant: tenant, scope: "user", user: user, settings: { "hotkeys" => { "ctrl+s" => "save" } })
    end

    post command_workspace_profile_path, params: { command: "Hide standby rate columns" }
    expect(response).to redirect_to(workspace_profile_path)
    follow_redirect!
    expect(response.body).to include("Pending preview")
    expect(response.body).to include("add /hidden_columns")

    as_tenant(tenant) do
      profile = WorkspaceProfile.find_by!(scope: "user", user_id: user.id)
      expect(profile.settings["hidden_columns"]).to be_blank
    end

    post apply_command_workspace_profile_path
    expect(response).to redirect_to(workspace_profile_path)
    follow_redirect!
    expect(response.body).to include("Undo last apply")

    as_tenant(tenant) do
      profile = WorkspaceProfile.find_by!(scope: "user", user_id: user.id)
      expect(profile.reload.settings["hidden_columns"]).to include("standby_rate")
      expect(profile.settings["hotkeys"]["ctrl+s"]).to eq("save")
    end

    post rollback_workspace_profile_path
    expect(response).to redirect_to(workspace_profile_path)
    follow_redirect!
    expect(response.body).not_to include("Undo last apply")

    as_tenant(tenant) do
      profile = WorkspaceProfile.find_by!(scope: "user", user_id: user.id)
      expect(profile.reload.settings["hidden_columns"]).to be_blank
      expect(profile.settings["hotkeys"]["ctrl+s"]).to eq("save")
    end
  end

  it "discards a pending preview without changing settings" do
    as_tenant(tenant) do
      WorkspaceProfile.create!(tenant: tenant, scope: "user", user: user, settings: {})
    end

    post command_workspace_profile_path, params: { command: "Map Ctrl+D to duplicate" }
    follow_redirect!
    expect(response.body).to include("Pending preview")

    post discard_command_workspace_profile_path
    follow_redirect!
    expect(response.body).not_to include("Pending preview")

    as_tenant(tenant) do
      profile = WorkspaceProfile.find_by!(scope: "user", user_id: user.id)
      expect(profile.reload.settings["hotkeys"]).to be_blank
    end
  end
end
