# frozen_string_literal: true

module Calc
  module Material
    module_function

    def d(value) = BigDecimal(value.to_s)

    def cost(activity_resource:, activity_qty:)
      ar = activity_resource
      per = ar.qty_per_unit.present? ? d(ar.qty_per_unit) : d(ar.qty)
      waste = d("1") + (d(ar.waste_pct) / d("100"))
      (d(ar.base_rate) * d(activity_qty) * per * waste).round(2)
    end
  end
end
