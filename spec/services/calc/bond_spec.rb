# frozen_string_literal: true

require "rails_helper"

RSpec.describe Calc::Bond do
  describe ".solve_total_with_bond" do
    it "returns subtotal when bond_tiers are empty" do
      expect(described_class.solve_total_with_bond("1000.00", [])).to eq(BigDecimal("1000.00"))
      expect(described_class.solve_total_with_bond("1000.00", nil)).to eq(BigDecimal("1000.00"))
    end

    it "solves a custom 2-tier schedule" do
      tiers = [
        { "up_to" => "100000.00", "rate" => "0.0200" },
        { "above" => "100000.00", "rate" => "0.0100" }
      ]
      # Band 1: T = S / 0.98
      s_low = BigDecimal("50000")
      t_low = described_class.solve_total_with_bond(s_low, tiers)
      expect(t_low).to eq((s_low / BigDecimal("0.98")).round(2))
      expect(t_low).to be <= BigDecimal("100000")

      # Band 2: T = (S + 1000) / 0.99  because base_bond at 100k@2% = 2000; prev*r = 1000
      s_high = BigDecimal("200000")
      t_high = described_class.solve_total_with_bond(s_high, tiers)
      expect(t_high).to eq(((s_high + BigDecimal("1000")) / BigDecimal("0.99")).round(2))
      expect(t_high).to be > BigDecimal("100000")
    end

    it "solves a 4-tier schedule" do
      tiers = [
        { "up_to" => "50000.00", "rate" => "0.0300" },
        { "up_to" => "200000.00", "rate" => "0.0200" },
        { "up_to" => "1000000.00", "rate" => "0.0100" },
        { "above" => "1000000.00", "rate" => "0.0050" }
      ]
      s = BigDecimal("10000")
      t = described_class.solve_total_with_bond(s, tiers)
      expect(t).to eq((s / BigDecimal("0.97")).round(2))
      expect(described_class.bond_on_total(t, tiers)).to eq((t - s).round(2))
    end

    it "matches the golden three-tier closed form" do
      tiers = [
        { "up_to" => "500000.00", "rate" => "0.0120" },
        { "up_to" => "2500000.00", "rate" => "0.0085" },
        { "above" => "2500000.00", "rate" => "0.0065" }
      ]
      s = BigDecimal("98298.0")
      t = described_class.solve_total_with_bond(s, tiers)
      expect(t).to eq(BigDecimal("99491.9"))
    end
  end
end
