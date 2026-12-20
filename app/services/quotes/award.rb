# frozen_string_literal: true

module Quotes
  # Awards a quote within its package (or revision) and optionally marks replace-self-perform.
  # Awarding a non-lowest competing quote requires decision_reason and rejects lower quotes.
  class Award
    class MissingDecisionReason < ArgumentError; end

    def self.call!(quote:, replace_self_perform: false, decision_reason: nil)
      new(quote, replace_self_perform, decision_reason).call!
    end

    def initialize(quote, replace_self_perform, decision_reason)
      @quote = quote
      @replace = ActiveModel::Type::Boolean.new.cast(replace_self_perform) || false
      @decision_reason = decision_reason.to_s.strip.presence
    end

    def call!
      Quote.transaction do
        lower = lower_competing_quotes
        if lower.any? && @decision_reason.blank?
          raise MissingDecisionReason,
                "decision_reason required when awarding above a lower quote"
        end

        siblings.find_each do |other|
          next if other.id == @quote.id
          next unless other.status == "awarded"
          next if lower.any? { |q| q.id == other.id }

          other.update!(status: "received", replaces_self_perform: false)
        end

        lower.each do |other|
          other.update!(
            status: "rejected",
            decision_reason: @decision_reason,
            replaces_self_perform: false
          )
          AuditEvent.record!(
            action: "quote.rejected",
            auditable: other,
            payload: {
              reason: @decision_reason,
              rejected_in_favor_of_quote_id: @quote.id
            }
          )
        end

        @quote.update!(
          status: "awarded",
          replaces_self_perform: @replace,
          decision_reason: @decision_reason
        )
        AuditEvent.record!(
          action: "quote.awarded",
          auditable: @quote,
          payload: {
            replaces_self_perform: @replace,
            quote_package_id: @quote.quote_package_id,
            decision_reason: @decision_reason,
            rejected_lower_quote_ids: lower.map(&:id)
          }
        )
      end
      @quote
    end

    private

    def siblings
      if @quote.quote_package_id.present?
        @quote.quote_package.quotes
      else
        @quote.bid_revision.quotes
      end
    end

    def lower_competing_quotes
      siblings.select do |other|
        other.id != @quote.id &&
          other.status.in?(%w[received invited awarded]) &&
          other.amount.to_d < @quote.amount.to_d
      end
    end
  end
end
