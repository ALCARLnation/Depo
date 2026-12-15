# frozen_string_literal: true

module WorkspaceProfiles
  # Deterministic natural-language → validated JSON Patch mapper for MVP workspace prefs.
  # (LLM-backed assist arrives in Milestone 5; this ships the validated patch contract now.)
  class CommandBar
    Result = Struct.new(:patches, :preview, :raw_command, keyword_init: true)

    def self.call(command:)
      new(command).call
    end

    def initialize(command)
      @command = command.to_s.strip
    end

    def call
      patches = []
      text = @command.downcase

      if text.match?(/hide\s+standby/)
        patches << { "op" => "add", "path" => "/hidden_columns", "value" => [ "standby_rate" ] }
      end

      if (m = text.match(/highlight.*?production.*?(\d+)\s*%/))
        pct = m[1]
        patches << {
          "op" => "add",
          "path" => "/conditional_highlights",
          "value" => [ { "field" => "production_rate", "op" => "pct_off_kit", "threshold" => pct } ]
        }
      end

      if text.match?(/group\s+storm.*?pipe/)
        patches << {
          "op" => "add",
          "path" => "/saved_views",
          "value" => [ { "name" => "storm_by_pipe", "group_by" => "pipe_size" } ]
        }
      end

      if (m = text.match(/map\s+(ctrl\+[a-z])\s+to\s+(\w+)/i))
        patches << {
          "op" => "add",
          "path" => "/hotkeys",
          "value" => { m[1].downcase => m[2].downcase }
        }
      end

      # Allow raw JSON Patch array after "patch:" prefix for power users / tests.
      if text.start_with?("patch:")
        patches = JSON.parse(@command.sub(/\Apatch:\s*/i, ""))
        raise ArgumentError, "patch must be an array" unless patches.is_a?(Array)
      end

      raise ArgumentError, "could not interpret command" if patches.empty?

      Result.new(
        patches: patches,
        preview: patches.map { |p| "#{p['op']} #{p['path']}" }.join("; "),
        raw_command: @command
      )
    end
  end
end
