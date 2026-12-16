# frozen_string_literal: true

require "rails_helper"

RSpec.describe Kits::DiffSet do
  it "builds side-by-side before/after rows for resource rate updates" do
    rows = described_class.side_by_side([
      {
        "op" => "update_resource_rate",
        "code" => "DZ-01",
        "operating_rate" => "72.0000",
        "before_operating_rate" => "60.0000"
      },
      {
        "op" => "update_resource_rate",
        "code" => "TRK-01",
        "operating_rate" => "48.0000",
        "before_operating_rate" => "40.0000"
      }
    ])

    expect(rows.size).to eq(2)
    expect(rows.first["label"]).to eq("DZ-01 Resource")
    expect(rows.first["changes"]).to eq([
      { "field" => "operating_rate", "before" => "60.0000", "after" => "72.0000" }
    ])
    expect(rows.last["code"]).to eq("TRK-01")
    expect(rows.first["summary"]).to include("operating_rate")
  end
end
