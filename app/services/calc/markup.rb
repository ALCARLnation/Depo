# frozen_string_literal: true

require "dentaku"

module Calc
  module Markup
    module_function

    def d(value) = BigDecimal(value.to_s)

    # Evaluate a Dentaku expression for markup. Variables must already be BigDecimal-friendly numerics.
    def evaluate(expression, variables)
      calculator = Dentaku::Calculator.new
      result = calculator.evaluate!(expression, variables.transform_values { |v| d(v) })
      d(result).round(2)
    end

    def standard(direct_cost, indirect_cost, markup_pct)
      ((d(direct_cost) + d(indirect_cost)) * d(markup_pct)).round(2)
    end
  end
end
