# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Calc
  module Bond
    module_function

    def d(value) = BigDecimal(value.to_s)

    # Algebraic solve T = S + bond(T) for any ordered N-tier sliding schedule
    # (up_to caps + final open/above tier) or a single flat rate. Empty ⇒ T = S.
    def solve_total_with_bond(subtotal_pre_bond, tiers = nil)
      s = d(subtotal_pre_bond)
      parsed = normalize_tiers(tiers)
      return s.round(2) if parsed.empty?

      if parsed.size == 1 && parsed.first[:cap].nil?
        r = parsed.first[:rate]
        return (s / (d("1") - r)).round(2)
      end

      prev_cap = d("0")
      base_bond = d("0")

      parsed.each do |tier|
        r = tier[:rate]
        raise "bond rate must be < 1" if r >= d("1")

        t = ((s + base_bond - (prev_cap * r)) / (d("1") - r)).round(2)
        cap = tier[:cap]
        return t if cap.nil? || t <= cap

        base_bond += (cap - prev_cap) * r
        prev_cap = cap
      end

      raise "unsupported bond tier configuration"
    end

    def bond_on_total(total, tiers = nil)
      t = d(total)
      parsed = normalize_tiers(tiers)
      return d("0") if parsed.empty?

      if parsed.size == 1 && parsed.first[:cap].nil?
        return (t * parsed.first[:rate]).round(2)
      end

      prev_cap = d("0")
      bond = d("0")

      parsed.each do |tier|
        r = tier[:rate]
        cap = tier[:cap]
        return (bond + (t - prev_cap) * r).round(2) if cap.nil? || t <= cap

        bond += (cap - prev_cap) * r
        prev_cap = cap
      end

      raise "unsupported bond tier configuration"
    end

    # Ordered [{ cap:, rate: }] — cap is BigDecimal for up_to bands, nil for open/above/flat.
    def normalize_tiers(tiers)
      rows = Array(tiers).map { |tier| tier.to_h.with_indifferent_access }
      capped = rows.select { |r| r[:up_to] }.sort_by { |r| d(r[:up_to]) }
      open_ended = rows.reject { |r| r[:up_to] }

      (capped + open_ended).map do |tier|
        {
          cap: tier[:up_to] ? d(tier[:up_to]) : nil,
          rate: d(tier[:rate])
        }
      end
    end
  end
end
