# frozen_string_literal: true

module Quotes
  # Awards a quote within its package (or revision) and optionally marks replace-self-perform.
  class Award
    def self.call!(quote:, replace_self_perform: false)
      new(quote, replace_self_perform).call!
    end

    def initialize(quote, replace_self_perform)
      @quote = quote
      @replace = ActiveModel::Type::Boolean.new.cast(replace_self_perform)
    end

    def call!
      Quote.transaction do
        siblings.find_each do |other|
          next if other.id == @quote.id
          next unless other.status == "awarded"

          other.update!(status: "received", replaces_self_perform: false)
        end

        @quote.update!(status: "awarded", replaces_self_perform: @replace)
        AuditEvent.record!(
          action: "quote.awarded",
          auditable: @quote,
          payload: { replaces_self_perform: @replace, quote_package_id: @quote.quote_package_id }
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
  end
end
