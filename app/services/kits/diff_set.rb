# frozen_string_literal: true

module Kits
  module DiffSet
    OP_TYPES = %w[
      upsert_cost_code
      update_resource_rate
      upsert_crew
      upsert_assembly
      update_formula_rule
      update_proposal_template
    ].freeze

    module_function

    def preview(ops)
      Array(ops).map { |op| preview_op(op.with_indifferent_access) }
    end

    # Structured before/after rows for domain-language side-by-side review UX.
    def side_by_side(ops)
      Array(ops).map { |op| side_by_side_op(op.with_indifferent_access) }
    end

    def preview_op(op)
      case op[:op]
      when "upsert_cost_code"
        "#{op[:code]} Cost Code: upsert #{op[:description]} (#{op[:cost_class]})"
      when "update_resource_rate"
        attrs = []
        attrs << "base_rate #{op[:before_base_rate]} -> #{op[:base_rate]}" if op[:base_rate]
        attrs << "operating_rate #{op[:before_operating_rate]} -> #{op[:operating_rate]}" if op[:operating_rate]
        attrs << "ownership_rate #{op[:before_ownership_rate]} -> #{op[:ownership_rate]}" if op[:ownership_rate]
        "#{op[:code]} Resource: #{attrs.join(', ').presence || 'rate update'}"
      when "upsert_crew"
        "#{op[:code]} Crew: upsert #{op[:description]} (#{Array(op[:members]).size} members)"
      when "upsert_assembly"
        "#{op[:code]} Assembly: upsert #{op[:description]}"
      when "update_formula_rule"
        "#{op[:code]} Formula: #{op[:before_expression]} -> #{op[:expression]}"
      when "update_proposal_template"
        "#{op[:code]} Proposal Template: update body/name"
      else
        op[:op].to_s
      end
    end

    def side_by_side_op(op)
      changes = case op[:op]
      when "update_resource_rate"
        %w[base_rate operating_rate ownership_rate standby_rate].filter_map do |field|
          after = op[field]
          next if after.blank?

          { "field" => field, "before" => op["before_#{field}"], "after" => after }
        end
      when "update_formula_rule"
        [ { "field" => "expression", "before" => op[:before_expression], "after" => op[:expression] } ]
      when "update_proposal_template"
        [].tap do |rows|
          if op[:name].present?
            rows << { "field" => "name", "before" => op[:before_name], "after" => op[:name] }
          end
          if op[:body_html].present?
            rows << { "field" => "body_html", "before" => "(previous)", "after" => "(updated)" }
          end
        end
      when "upsert_cost_code"
        [ {
          "field" => "cost_code",
          "before" => op.dig(:before, "description") || "—",
          "after" => "#{op[:description]} (#{op[:cost_class]})"
        } ]
      when "upsert_crew", "upsert_assembly"
        [ {
          "field" => op[:op].delete_prefix("upsert_"),
          "before" => op.dig(:before, "description") || "—",
          "after" => op[:description].presence || "upsert"
        } ]
      else
        [ { "field" => "op", "before" => "—", "after" => op[:op].to_s } ]
      end

      {
        "op" => op[:op].to_s,
        "code" => op[:code].to_s,
        "label" => side_by_side_label(op),
        "changes" => changes,
        "summary" => preview_op(op)
      }
    end

    def side_by_side_label(op)
      case op[:op]
      when "update_resource_rate" then "#{op[:code]} Resource"
      when "upsert_cost_code" then "#{op[:code]} Cost Code"
      when "upsert_crew" then "#{op[:code]} Crew"
      when "upsert_assembly" then "#{op[:code]} Assembly"
      when "update_formula_rule" then "#{op[:code]} Formula"
      when "update_proposal_template" then "#{op[:code]} Proposal Template"
      else op[:op].to_s
      end
    end

    def invert(ops)
      Array(ops).reverse.map { |op| invert_op(op.with_indifferent_access) }.compact
    end

    def invert_op(op)
      case op[:op]
      when "update_resource_rate"
        {
          "op" => "update_resource_rate",
          "code" => op[:code],
          "base_rate" => op[:before_base_rate],
          "operating_rate" => op[:before_operating_rate],
          "ownership_rate" => op[:before_ownership_rate],
          "standby_rate" => op[:before_standby_rate],
          "before_base_rate" => op[:base_rate],
          "before_operating_rate" => op[:operating_rate],
          "before_ownership_rate" => op[:ownership_rate],
          "before_standby_rate" => op[:standby_rate]
        }.compact
      when "update_formula_rule"
        {
          "op" => "update_formula_rule",
          "code" => op[:code],
          "expression" => op[:before_expression],
          "before_expression" => op[:expression],
          "rule_type" => op[:rule_type],
          "description" => op[:description]
        }.compact
      when "update_proposal_template"
        {
          "op" => "update_proposal_template",
          "code" => op[:code],
          "name" => op[:before_name] || op[:name],
          "body_html" => op[:before_body_html] || op[:body_html],
          "before_name" => op[:name],
          "before_body_html" => op[:body_html]
        }.compact
      when "upsert_cost_code", "upsert_crew", "upsert_assembly"
        # Revert of upsert is restore-from-before snapshot when provided; else no-op marker.
        if op[:before].present?
          op[:before].merge("op" => op[:op])
        else
          nil
        end
      else
        nil
      end
    end
  end
end
