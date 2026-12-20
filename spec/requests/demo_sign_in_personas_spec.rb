# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Demo sign-in personas", type: :request do
  before do
    Tenant.find_by(slug: Seeds::DemoWorkspace::TENANT_SLUG) ||
      create_tenant!(slug: Seeds::DemoWorkspace::TENANT_SLUG, name: "Front Range Heavy Civil")
  end

  it "shows persona quick-fills when demo-civil exists" do
    get new_session_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Demo walkthrough")
    expect(response.body).to include("Estimator")
    expect(response.body).to include("Admin (owner)")
    expect(response.body).to include("Executive (viewer)")
    expect(response.body).to include(ERB::Util.url_encode(Seeds::DemoWorkspace::ESTIMATOR_EMAIL))
    expect(response.body).to include(Seeds::DemoWorkspace::PASSWORD)
  end

  it "prefills tenant + email from persona query params" do
    get new_session_path(
      tenant_slug: Seeds::DemoWorkspace::TENANT_SLUG,
      email_address: Seeds::DemoWorkspace::ESTIMATOR_EMAIL
    )
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(%(value="#{Seeds::DemoWorkspace::TENANT_SLUG}"))
    expect(response.body).to include(%(value="#{Seeds::DemoWorkspace::ESTIMATOR_EMAIL}"))
  end

  it "hides the demo strip when demo personas are unavailable" do
    allow(Demo::SignInPersonas).to receive(:all).and_return([])

    get new_session_path
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Demo walkthrough")
    expect(response.body).not_to include("Estimator")
  end
end
