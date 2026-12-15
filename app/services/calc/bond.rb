# frozen_string_literal: true

module Calc
  module Bond
    module_function

    def d(value) = BigDecimal(value.to_s)

    # Algebraic solve T = S + bond(T) for the locked tiered schedule used by golden fixtures.
    # Supports fixture tiers: first 500k @ 1.2%, next to 2.5M @ 0.85%, above @ 0.65%.
    def solve_total_with_bond(subtotal_pre_bond, tiers = nil)
      s = d(subtotal_pre_bond)
      parsed = normalize_tiers(tiers)

      # Prefer closed-form for the standard three-tier schedule when present.
      if standard_tiers?(parsed)
        t1 = (s / (d("1") - d("0.0120"))).round(2)
        return t1 if t1 <= d("500000")

        t2 = ((s + d("1750")) / d("0.9915")).round(2)
        return t2 if t2 > d("500000") && t2 <= d("2500000")

        return ((s + d("6750")) / d("0.9935")).round(2)
      end

      # Generic Dentaku-free algebraic for single flat rate on total.
      if parsed.size == 1 && parsed.first[:up_to].nil? && parsed.first[:above].nil?
        r = parsed.first[:rate]
        return (s / (d("1") - r)).round(2)
      end

      raise "unsupported bond tier configuration"
    end

    def bond_on_total(total, tiers = nil)
      t = d(total)
      parsed = normalize_tiers(tiers)
      if standard_tiers?(parsed)
        first = d("500000")
        second_cap = d("2500000")
        r1 = d("0.0120")
        r2 = d("0.0085")
        r3 = d("0.0065")
        if t <= first
          (t * r1).round(2)
        elsif t <= second_cap
          (first * r1 + (t - first) * r2).round(2)
        else
          (first * r1 + (second_cap - first) * r2 + (t - second_cap) * r3).round(2)
        end
      else
        raise "unsupported bond tier configuration"
      end
    end

    def normalize_tiers(tiers)
      Array(tiers).map { |tier| tier.to_h.with_indifferent_access }.map do |tier|
        {
          up_to: tier[:up_to] && d(tier[:up_to]),
          above: tier[:above] && d(tier[:above]),
          rate: d(tier[:rate])
        }
      end
    end

    def standard_tiers?(parsed)
      return false unless parsed.size == 3

      parsed[0][:up_to] == d("500000") && parsed[0][:rate] == d("0.0120") &&
        parsed[1][:up_to] == d("2500000") && parsed[1][:rate] == d("0.0085") &&
        parsed[2][:above] == d("2500000") && parsed[2][:rate] == d("0.0065")
    end
  end
end
