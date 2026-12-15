# frozen_string_literal: true

class WorkspaceProfilesController < ApplicationController
  def show
    @resolved = WorkspaceProfiles::Resolver.call(
      tenant: Current.tenant,
      user: Current.user,
      division_key: params[:division_key]
    )
    @user_profile = WorkspaceProfile.find_or_initialize_by(
      tenant: Current.tenant,
      scope: "user",
      user_id: Current.user.id
    ) do |p|
      p.settings = {}
    end
  end

  def command
    result = WorkspaceProfiles::CommandBar.call(command: params.require(:command))
    profile = WorkspaceProfile.find_or_create_by!(
      tenant: Current.tenant,
      scope: "user",
      user_id: Current.user.id
    ) { |p| p.settings = {} }

    WorkspaceProfiles::PatchApplier.call!(profile: profile, patches: result.patches)
    redirect_to workspace_profile_path, notice: "Applied: #{result.preview}"
  rescue StandardError => e
    redirect_to workspace_profile_path, alert: e.message
  end
end
