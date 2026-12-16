# frozen_string_literal: true

class WorkspaceProfilesController < ApplicationController
  def show
    @division_key = params[:division_key].presence
    @resolved = WorkspaceProfiles::Resolver.call(
      tenant: Current.tenant,
      user: Current.user,
      division_key: @division_key
    )
    @layers = Array(@resolved["layers"])
    @user_profile = WorkspaceProfile.find_or_initialize_by(
      tenant: Current.tenant,
      scope: "user",
      user_id: Current.user.id
    ) do |p|
      p.settings = {}
    end
    @pending_command = session[:workspace_command_pending]
    @rollback_available = session[:workspace_settings_rollback].present?
  end

  # Interpret NL command → stash validated patches for preview (do not apply yet).
  def command
    result = WorkspaceProfiles::CommandBar.call(command: params.require(:command))
    session[:workspace_command_pending] = {
      "patches" => result.patches,
      "preview" => result.preview,
      "command" => result.raw_command
    }
    redirect_to workspace_profile_path, notice: "Preview ready — apply to save, or discard."
  rescue StandardError => e
    redirect_to workspace_profile_path, alert: e.message
  end

  # Apply pending patches; snapshot prior settings for instant rollback.
  def apply_command
    pending = session[:workspace_command_pending]
    raise ArgumentError, "no pending command to apply" if pending.blank?

    profile = user_profile!
    session[:workspace_settings_rollback] = {
      "profile_id" => profile.id,
      "settings" => deep_dup_settings(profile.settings || {})
    }
    WorkspaceProfiles::PatchApplier.call!(profile: profile, patches: pending["patches"])
    session.delete(:workspace_command_pending)
    redirect_to workspace_profile_path, notice: "Applied: #{pending['preview']}. Undo available."
  rescue StandardError => e
    redirect_to workspace_profile_path, alert: e.message
  end

  def discard_command
    session.delete(:workspace_command_pending)
    redirect_to workspace_profile_path, notice: "Preview discarded."
  end

  def rollback
    snap = session.delete(:workspace_settings_rollback)
    raise ArgumentError, "nothing to undo" if snap.blank?

    profile = user_profile!
    raise ArgumentError, "rollback profile mismatch" if profile.id != snap["profile_id"].to_i

    profile.update!(settings: snap["settings"] || {})
    AuditEvent.record!(
      action: "workspace_profile.rolled_back",
      auditable: profile,
      payload: { source: "command_bar" }
    )
    redirect_to workspace_profile_path, notice: "Workspace prefs restored (undo)."
  rescue StandardError => e
    redirect_to workspace_profile_path, alert: e.message
  end

  private

  def user_profile!
    WorkspaceProfile.find_or_create_by!(
      tenant: Current.tenant,
      scope: "user",
      user_id: Current.user.id
    ) { |p| p.settings = {} }
  end

  def deep_dup_settings(obj)
    case obj
    when Hash then obj.transform_values { |v| deep_dup_settings(v) }
    when Array then obj.map { |v| deep_dup_settings(v) }
    else obj
    end
  end
end
