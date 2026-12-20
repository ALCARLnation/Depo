# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Dashboard walkthrough hub", type: :request do
  it "renders demo walkthrough links for seeded demo-civil" do
    result = Seeds::DemoWorkspace.call!(io: StringIO.new)
    post session_path, params: {
      tenant_slug: result.tenant.slug,
      email_address: result.estimator.email_address,
      password: Seeds::DemoWorkspace::PASSWORD
    }
    Current.tenant = result.tenant

    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Demo walkthrough")
    expect(response.body).to include("Bid grid")
    expect(response.body).to include("Assist runs")
    {
      "Assist — Draft from similar" => result.similar_run,
      "Assist — Outlier scan" => result.outlier_run,
      "Assist — Quote parse" => result.quote_parse_run,
      "Assist — Proposal prose" => result.prose_run
    }.each do |title, run|
      expect(response.body).to include(title)
      expect(response.body).to include(estimate_assist_run_path(run))
    end
    expect(response.body).to include(bid_bid_revision_path(result.bid, result.revision))
    expect(response.body).to include(summary_bid_bid_revision_path(result.bid, result.revision))
    expect(response.body).not_to include(">Audit trail<")
  end

  it "omits the hub for a non-demo tenant" do
    tenant = create_tenant!
    user = create_user!(tenant: tenant, role: "estimator")
    sign_in_as(user)

    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Demo walkthrough")
  end

  it "shows Audit step for demo admin" do
    result = Seeds::DemoWorkspace.call!(io: StringIO.new)
    post session_path, params: {
      tenant_slug: result.tenant.slug,
      email_address: result.admin.email_address,
      password: Seeds::DemoWorkspace::PASSWORD
    }
    Current.tenant = result.tenant

    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Audit trail")
    expect(response.body).to include(audit_events_path)
  end
end
