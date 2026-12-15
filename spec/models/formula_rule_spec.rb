# frozen_string_literal: true

require "rails_helper"

RSpec.describe FormulaRule, type: :model do
  it "rejects eval-style expressions" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    kit = as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) }

    as_tenant(tenant) do
      rule = kit.formula_rules.new(
        tenant: tenant,
        code: "BAD",
        rule_type: "other",
        expression: "eval('1+1')"
      )
      expect(rule).not_to be_valid
    end
  end
end
