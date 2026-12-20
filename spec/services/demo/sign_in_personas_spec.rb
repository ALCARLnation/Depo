# frozen_string_literal: true

require "rails_helper"

RSpec.describe Demo::SignInPersonas do
  describe ".all" do
    it "returns empty when demo-civil is missing" do
      allow(Tenancy::Rls).to receive(:from_slug).with(Seeds::DemoWorkspace::TENANT_SLUG).and_return(nil)
      expect(described_class.all).to eq([])
    end

    it "returns three personas when demo-civil exists" do
      # db:prepare may already seed demo-civil — find or create.
      Tenant.find_by(slug: Seeds::DemoWorkspace::TENANT_SLUG) ||
        create_tenant!(slug: Seeds::DemoWorkspace::TENANT_SLUG, name: "Demo")
      expect(described_class.available?).to eq(true)
      expect(described_class.all.map(&:email)).to eq([
        Seeds::DemoWorkspace::ESTIMATOR_EMAIL,
        Seeds::DemoWorkspace::ADMIN_EMAIL,
        Seeds::DemoWorkspace::VIEWER_EMAIL
      ])
    end
  end
end
