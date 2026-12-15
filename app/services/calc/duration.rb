# frozen_string_literal: true

module Calc
  module Duration
    module_function

    def d(value) = BigDecimal(value.to_s)

    def split_shift_hours(duration_hours, shift)
      remaining = d(duration_hours)
      st_per = d(shift[:st_hrs_per_shift] || shift["st_hrs_per_shift"])
      shift_len = d(shift[:default_shift_hrs] || shift["default_shift_hrs"])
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
  end
end
