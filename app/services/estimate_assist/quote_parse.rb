# frozen_string_literal: true

require "csv"

module EstimateAssist
  # Parses a simple CSV price sheet and opens a reviewable KitChangeProposal (never auto-publishes).
  class QuoteParse
    def self.call(bid_revision, input:, requested_by:)
      new(bid_revision, input, requested_by).call
    end

    def initialize(bid_revision, input, requested_by)
      @revision = bid_revision
      @input = (input || {}).with_indifferent_access
      @user = requested_by
    end

    def call
      csv_text = @input[:csv].to_s
      raise ArgumentError, "csv input required" if csv_text.blank?

      kit = KitRevision.unscoped_for_tenant(@revision.tenant).published.order(version: :desc).first
      raise "no published kit" unless kit

      ops = []
      CSV.parse(csv_text, headers: true).each do |row|
        code = row["code"].presence || row["resource_code"]
        rate = row["operating_rate"].presence || row["rate"]
        next if code.blank? || rate.blank?

        resource = kit.resources.find_by(code: code.to_s.strip)
        next unless resource

        ops << {
          "op" => "update_resource_rate",
          "code" => resource.code,
          "operating_rate" => Bids::DecimalFormat.call(EstimateInput.decimal(:rate, rate)),
          "before_operating_rate" => Bids::DecimalFormat.call(resource.operating_rate)
        }
      end

      raise ArgumentError, "no matching resources in CSV" if ops.empty?

      proposal = KitChangeProposal.create!(
        tenant: @revision.tenant,
        base_kit_revision: kit,
        author_type: "ai_agent",
        author_user: @user,
        title: @input[:title].presence || "AI rate sheet parse (#{ops.size} resources)",
        rationale: @input[:rationale].presence || "EstimateAssist quote_parse from CSV price sheet",
        evidence_refs: [ { "source" => "estimate_assist", "run_type" => "quote_parse" } ],
        diff_set: ops
      )

      [
        {
          "source" => "quote_parse",
          "severity" => "info",
          "code" => "kit_change_proposal_opened",
          "kit_change_proposal_id" => proposal.id,
          "message" => "Opened KitChangeProposal ##{proposal.id} with #{ops.size} rate update op(s) for human review.",
          "ops_count" => ops.size
        }
      ]
    end
  end
end
