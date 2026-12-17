# frozen_string_literal: true

module Calc
  module Duration
    module_function

    def d(value) = BigDecimal(value.to_s)

    def split_shift_hours(duration_hours, shift)
      remaining = d(duration_hours)
      st_per = d(shift[:st_hrs_per_shift] || shift["st_hrs_per_shift"])
      shift_len = d(shift[:default_shift_hrs] || shift["default_shift_hrs"])
      raise ArgumentError, "Shift length must be positive" unless shift_len.positive?
      return [ d("0"), d("0") ] unless remaining.positive?

      # Split full shifts algebraically so a tiny production rate cannot
      # turn one grid edit into billions of loop iterations.
      shifts, tail = remaining.divmod(shift_len)
      st = shifts * [ st_per, shift_len ].min + [ tail, st_per ].min
      ot = remaining - st
      [ st.round(4), ot.round(4) ]
    end
  end
end
