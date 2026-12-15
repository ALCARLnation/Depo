# frozen_string_literal: true

module WorkspaceProfiles
  # Applies a validated RFC6902-ish JSON Patch (add/replace/remove) to a WorkspaceProfile.settings.
  class PatchApplier
    OPS = %w[add replace remove].freeze

    def self.call!(profile:, patches:)
      new(profile, patches).call!
    end

    def initialize(profile, patches)
      @profile = profile
      @patches = Array(patches)
    end

    def call!
      settings = deep_dup(@profile.settings || {})
      @patches.each { |patch| apply_op!(settings, patch.with_indifferent_access) }
      validate_keys!(settings)
      @profile.update!(settings: settings)
      AuditEvent.record!(
        action: "workspace_profile.patched",
        auditable: @profile,
        payload: { ops: @patches.size }
      )
      @profile
    end

    private

    def apply_op!(settings, patch)
      op = patch.fetch(:op).to_s
      path = patch.fetch(:path).to_s
      raise ArgumentError, "unsupported op #{op}" unless OPS.include?(op)
      raise ArgumentError, "path must start with /" unless path.start_with?("/")

      keys = path.split("/").drop(1)
      raise ArgumentError, "empty path" if keys.empty?
      raise ArgumentError, "unknown root key #{keys.first}" unless WorkspaceProfile::ALLOWED_SETTING_KEYS.include?(keys.first)

      case op
      when "add", "replace"
        set_path!(settings, keys, patch[:value])
      when "remove"
        remove_path!(settings, keys)
      end
    end

    def set_path!(hash, keys, value)
      *parents, leaf = keys
      node = parents.reduce(hash) do |acc, key|
        acc[key] = {} unless acc[key].is_a?(Hash)
        acc[key]
      end
      node[leaf] = value
    end

    def remove_path!(hash, keys)
      *parents, leaf = keys
      node = parents.reduce(hash) { |acc, key| acc.is_a?(Hash) ? acc[key] : nil }
      node.delete(leaf) if node.is_a?(Hash)
    end

    def validate_keys!(settings)
      unknown = settings.keys.map(&:to_s) - WorkspaceProfile::ALLOWED_SETTING_KEYS
      raise ArgumentError, "unknown settings keys: #{unknown.join(', ')}" if unknown.any?
    end

    def deep_dup(obj)
      case obj
      when Hash then obj.transform_values { |v| deep_dup(v) }
      when Array then obj.map { |v| deep_dup(v) }
      else obj
      end
    end
  end
end
