# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Quote PDF download", type: :request do
  let(:tenant) { create_tenant! }
  let(:user) { create_user!(tenant: tenant, role: "estimator") }
  let(:admin) { create_user!(tenant: tenant, role: "admin", email: "adm-#{SecureRandom.hex(3)}@example.com") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "PDF Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }
  let(:package) do
    as_tenant(tenant) do
      revision.quote_packages.create!(tenant: tenant, name: "Haul", scope_description: "Trucking")
    end
  end
  let(:quote) do
    as_tenant(tenant) do
      q = package.quotes.create!(
        tenant: tenant,
        bid_revision: revision,
        vendor_name: "PipeCo",
        amount: "1000.00",
        status: "received"
      )
      q.pdf_attachment.attach(
        io: File.open(Rails.root.join("spec/fixtures/files/demo_subquote.pdf"), "rb"),
        filename: "pipeco-quote.pdf",
        content_type: "application/pdf"
      )
      q
    end
  end

  before { sign_in_as(user) }

  it "downloads an attached quote PDF" do
    get download_bid_bid_revision_quote_package_quote_path(bid, revision, package, quote)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/pdf")
    expect(response.body).to start_with("%PDF")
    expect(response.headers["Content-Disposition"]).to include("pipeco-quote.pdf")
  end

  it "404s when no PDF is attached" do
    bare = as_tenant(tenant) do
      package.quotes.create!(
        tenant: tenant,
        bid_revision: revision,
        vendor_name: "NoPdf Co",
        amount: "900.00",
        status: "received"
      )
    end

    get download_bid_bid_revision_quote_package_quote_path(bid, revision, package, bare)
    expect(response).to have_http_status(:not_found)
  end
end
