# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Bids
  module DecimalFormat
    module_function

    # Fixed-scale decimal string without Ruby Float.
    def call(value, scale = 4)
      return nil if value.nil?

      bd = BigDecimal(value.to_s).round(scale)
      sign = bd.negative? ? "-" : ""
      bd = bd.abs
      whole, frac = bd.to_s("F").split(".", 2)
      frac ||= ""
      "#{sign}#{whole}.#{frac.ljust(scale, '0')[0, scale]}"
    end
  end
end
