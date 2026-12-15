# frozen_string_literal: true

require "bigdecimal"

# Pure BigDecimal helpers for golden fixture consistency checks (pre–Calc::Engine).
module GoldenEstimateMath
  module_function

  def d(value)
    BigDecimal(value.to_s)
  end

  def burdened_labor_rate(base_rate, burden, ot_mult: d("1"))
    base = d(base_rate)
    tax = d(burden.fetch("payroll_tax_pct"))
    wc = d(burden.fetch("workers_comp_pct"))
    fringe = d(burden.fetch("union_fringe_per_hr"))
    (base * ot_mult * (d("1") + tax + wc) + fringe).round(4)
  end

  def labor_cost(base_rate, st_hrs, ot_hrs, burden)
    ot_mult = d(burden.fetch("ot_multiplier"))
    st_rate = burdened_labor_rate(base_rate, burden)
    ot_rate = burdened_labor_rate(base_rate, burden, ot_mult: ot_mult)
    ((st_rate * d(st_hrs)) + (ot_rate * d(ot_hrs))).round(2)
  end

  def split_shift_hours(duration_hours, shift)
    remaining = d(duration_hours)
    st_per = d(shift.fetch("st_hrs_per_shift"))
    shift_len = d(shift.fetch("default_shift_hrs"))
    st = d("0")
    ot = d("0")
    while remaining > 0
      chunk = [ remaining, shift_len ].min
      if chunk <= st_per
        st += chunk
      else
        st += st_per
        ot += (chunk - st_per)
      end
      remaining -= chunk
    end
    [ st.round(4), ot.round(4) ]
  end

  def bond_on_total(total)
    t = d(total)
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
  end

  def solve_total_with_bond(subtotal_pre_bond)
    s = d(subtotal_pre_bond)
    t1 = (s / (d("1") - d("0.0120"))).round(2)
    return t1 if t1 <= d("500000")

    t2 = ((s + d("1750")) / d("0.9915")).round(2)
    return t2 if t2 > d("500000") && t2 <= d("2500000")

    ((s + d("6750")) / d("0.9935")).round(2)
  end

  def assert_no_floats!(obj, path = "root")
    case obj
    when Float
      raise "Float found at #{path}: #{obj.inspect}"
    when Hash
      obj.each { |k, v| assert_no_floats!(v, "#{path}.#{k}") }
    when Array
      obj.each_with_index { |v, i| assert_no_floats!(v, "#{path}[#{i}]") }
    end
  end
end
