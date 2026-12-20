# frozen_string_literal: true

module EstimateValues
  extend ActiveSupport::Concern

  class_methods do
    def estimate_values(*fields, positive: false)
      validate do
        fields.each do |field|
          next unless attribute_came_from_user?(field.to_s)

          raw = read_attribute_before_type_cast(field)
          column = self.class.columns_hash.fetch(field.to_s)
          next if raw.nil? && column.null

          EstimateInput.decimal(field, raw, positive: positive, scale: column.scale)
        rescue ArgumentError => e
          errors.add(:base, e.message)
        end
      end
    end
  end
end
