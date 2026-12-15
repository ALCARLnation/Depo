# frozen_string_literal: true

module Calc
  module Equipment
    module_function

    def d(value) = BigDecimal(value.to_s)

    def cost(activity_resource:, duration_hours:)
      ar = activity_resource
      qty = d(ar.qty) * d(ar.utilization_factor)
      hours = d(duration_hours)
      rate =
        if ar.use_standby
          d(ar.standby_rate)
        else
          (d(ar.ownership_rate) + d(ar.operating_rate)).round(4)
        end
      (rate * hours * qty).round(2)
    end
  end
end
