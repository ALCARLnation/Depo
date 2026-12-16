# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Owner BidItems sample CSV", type: :request do
  it "downloads the sample CSV and imports its alternate rows" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Sample CSV Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
    end

    sign_in_as(estimator)
    get sample_owner_items_bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/csv")
    expect(response.body).to include("owner_item_no,description,qty,unit,item_type")
    expect(response.body).to include("ALT-CURB")
    expect(response.body).to include("alternate")

    post import_bid_bid_revision_path(bid, revision), params: {
      csv: fixture_file_upload("demo_owner_bid_items.csv", "text/csv")
    }
    expect(response).to redirect_to(bid_bid_revision_path(bid, revision))

    as_tenant(tenant) do
      nos = revision.bid_items.reload.map(&:owner_item_no)
      expect(nos).to include("ALT-CURB", "ALT-STRIP")
      expect(revision.bid_items.where(item_type: "alternate").count).to eq(2)
    end
  end
end
