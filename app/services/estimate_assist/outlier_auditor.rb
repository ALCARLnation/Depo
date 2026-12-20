# frozen_string_literal: true

module EstimateAssist
  # Flags zero-dollar items, missing mob/demob, production outliers, expired quotes,
  # and extreme sold-vs-balanced unbalance.
  class OutlierAuditor
    # Same 10% bar as rate-override rationale; sold $/u beyond this vs balanced is "extreme".
    EXTREME_UNBALANCE_PCT = BigDecimal("0.10")

    def self.call(bid_revision)
      new(bid_revision).call
    end

    def self.extreme_unbalance?(item)
      new(item.bid_revision).extreme_unbalance?(item)
    end

    def initialize(bid_revision)
      @revision = bid_revision
    end

    def call
      suggestions = []
      items = @revision.bid_items.includes(activities: :activity_resources)

      items.each do |item|
        if item.direct? && item.direct_cost.to_d.zero? && item.activities.any?
          suggestions << suggestion(
            severity: "high",
            code: "zero_dollar_item",
            bid_item_id: item.id,
            message: "Direct item #{item.owner_item_no} has $0.00 direct cost with activities present."
          )
        end

        if extreme_unbalance?(item)
          bal = item.balanced_unit_price.to_d
          sold = item.sold_unit_price.to_d
          pct = ((sold - bal).abs / bal * 100).round(1)
          suggestions << suggestion(
            severity: "high",
            code: "extreme_unbalanced",
            bid_item_id: item.id,
            message: "Bid item #{item.owner_item_no} sold #{Bids::DecimalFormat.call(sold)} " \
                     "deviates #{pct}% from balanced #{Bids::DecimalFormat.call(bal)} " \
                     "(threshold #{(EXTREME_UNBALANCE_PCT * 100).to_i}%)."
          )
        end
      end

      descriptions = items.map { |i| i.description.to_s.downcase }
      unless descriptions.any? { |d| d.include?("mob") || d.include?("mobilization") }
        suggestions << suggestion(
          severity: "medium",
          code: "missing_mob",
          message: "No mobilization / mob item detected on this revision."
        )
      end
      unless descriptions.any? { |d| d.include?("demob") || d.include?("demobilization") }
        suggestions << suggestion(
          severity: "low",
          code: "missing_demob",
          message: "No demobilization item detected on this revision."
        )
      end

      current_activity_ids = items.flat_map { |i| i.activities.map(&:id) }
      historical_avg = historical_production_avg(exclude_ids: current_activity_ids)
      items.flat_map(&:activities).each do |activity|
        next if activity.production_rate.blank? || historical_avg.nil? || historical_avg.zero?

        rate = activity.production_rate.to_d
        next if rate.zero?

        deviation = ((rate - historical_avg) / historical_avg).abs
        next unless deviation > BigDecimal("0.25")

        suggestions << suggestion(
          severity: "medium",
          code: "production_outlier",
          bid_item_id: activity.bid_item_id,
          activity_id: activity.id,
          message: "Activity '#{activity.description}' production #{Bids::DecimalFormat.call(rate)} " \
                   "deviates >25% from tenant history avg #{Bids::DecimalFormat.call(historical_avg)}."
        )
      end

      if @revision.quote_packages.any? && @revision.quotes.received.none?
        suggestions << suggestion(
          severity: "medium",
          code: "no_received_quotes",
          message: "Quote packages exist but no received subcontractor quotes yet."
        )
      end

      @revision.quotes.expired.find_each do |quote|
        suggestions << suggestion(
          severity: "high",
          code: "expired_quote",
          quote_id: quote.id,
          quote_package_id: quote.quote_package_id,
          message: "Sub quote from #{quote.vendor_name} expired on #{quote.valid_until} " \
                   "(amount #{Bids::DecimalFormat.call(quote.amount, 2)})."
        )
      end

      suggestions
    end

    def extreme_unbalance?(item)
      return false unless item.direct?
      return false if item.sold_unit_price.blank? || item.balanced_unit_price.blank?

      bal = item.balanced_unit_price.to_d
      return false if bal.zero?

      ((item.sold_unit_price.to_d - bal).abs / bal) > EXTREME_UNBALANCE_PCT
    end

    private

    def suggestion(**attrs)
      attrs.merge("source" => "outlier_scan").stringify_keys
    end

    def historical_production_avg(exclude_ids:)
      scope = Activity.unscoped_for_tenant(@revision.tenant).where.not(production_rate: nil)
      scope = scope.where.not(id: exclude_ids) if exclude_ids.any?
      rates = scope.limit(500).pluck(:production_rate)
      return nil if rates.empty?

      rates.map { |r| BigDecimal(r.to_s) }.sum / rates.size
    end
  end
end
