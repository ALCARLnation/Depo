# frozen_string_literal: true

module Calc
  module Labor
    module_function

    def d(value) = BigDecimal(value.to_s)

    def burdened_rate(base_rate, burden, ot_mult: d("1"))
      base = d(base_rate)
      tax = d(burden[:payroll_tax_pct] || burden["payroll_tax_pct"])
      wc = d(burden[:workers_comp_pct] || burden["workers_comp_pct"])
      fringe = d(burden[:union_fringe_per_hr] || burden["union_fringe_per_hr"])
      (base * ot_mult * (d("1") + tax + wc) + fringe).round(4)
    end

    def cost(base_rate:, st_hours:, ot_hours:, burden:)
      ot_mult = d(burden[:ot_multiplier] || burden["ot_multiplier"] || "1.5")
      st_rate = burdened_rate(base_rate, burden)
      ot_rate = burdened_rate(base_rate, burden, ot_mult: ot_mult)
      ((st_rate * d(st_hours)) + (ot_rate * d(ot_hours))).round(2)
    end
  end
end
