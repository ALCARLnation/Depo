# frozen_string_literal: true

module EstimateAssist
  # Dispatches deterministic assist analyzers (LLM-pluggable later). Never mutates live kits/rates.
  module Runner
    module_function

    def execute(run)
      case run.run_type
      when "outlier_scan"
        OutlierAuditor.call(run.bid_revision)
      when "draft_from_similar"
        DraftFromSimilar.call(run.bid_revision, input: run.input)
      when "quote_parse"
        QuoteParse.call(run.bid_revision, input: run.input, requested_by: run.requested_by)
      when "proposal_prose"
        ProposalProse.call(run.bid_revision)
      else
        raise ArgumentError, "unknown run_type #{run.run_type}"
      end
    end
  end
end
