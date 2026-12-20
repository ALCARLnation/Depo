# frozen_string_literal: true

# Validate before Rails can coerce "12abc" to 12 or round a decimal to the
# database scale. IDs are PostgreSQL bigints. User-entered decimals are text.
module EstimateInput
  module_function

  def id(value)
    unless (value.is_a?(Integer) || value.is_a?(String)) && value.to_s.match?(/\A[1-9]\d{0,18}\z/) &&
        value.to_i <= 9_223_372_036_854_775_807
      raise ArgumentError, "Invalid record identifier"
    end
    value.to_i
  end

  def decimal(field, value, positive: false, scale: 4)
    raw = case value
    when BigDecimal then value.to_s("F")
    when Integer then value.to_s
    when String then value.strip
    end
    unless raw&.match?(/\A(?:\d{1,#{18 - scale}}(?:\.\d{1,#{scale}})?|\.\d{1,#{scale}})\z/)
      raise ArgumentError, "#{field.to_s.humanize} requires a nonnegative decimal with up to #{scale} decimal places"
    end

    number = BigDecimal(raw)
    raise ArgumentError, "#{field.to_s.humanize} must be positive" if positive && number.zero?

    number
  end
end
