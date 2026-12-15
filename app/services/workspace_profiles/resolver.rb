# frozen_string_literal: true

module WorkspaceProfiles
  # Merges Company → Division → User workspace settings (later scopes win).
  class Resolver
    def self.call(tenant:, user:, division_key: nil)
      new(tenant, user, division_key).call
    end

    def initialize(tenant, user, division_key)
      @tenant = tenant
      @user = user
      @division_key = division_key.presence
    end

    def call
      merged = {}
      layers.each { |layer| merged = deep_merge(merged, layer.settings || {}) }
      {
        "settings" => merged,
        "layers" => layers.map { |p| { "id" => p.id, "scope" => p.scope, "division_key" => p.division_key, "user_id" => p.user_id } }
      }
    end

    private

    def layers
      profiles = []
      company = WorkspaceProfile.find_by(tenant: @tenant, scope: "company", division_key: nil, user_id: nil)
      profiles << company if company

      if @division_key
        division = WorkspaceProfile.find_by(tenant: @tenant, scope: "division", division_key: @division_key, user_id: nil)
        profiles << division if division
      end

      user_profile = WorkspaceProfile.find_by(tenant: @tenant, scope: "user", user_id: @user.id)
      profiles << user_profile if user_profile
      profiles
    end

    def deep_merge(base, overlay)
      base.merge(overlay) do |_key, old_val, new_val|
        if old_val.is_a?(Hash) && new_val.is_a?(Hash)
          deep_merge(old_val, new_val)
        else
          new_val
        end
      end
    end
  end
end
