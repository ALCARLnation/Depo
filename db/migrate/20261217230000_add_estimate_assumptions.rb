# frozen_string_literal: true

class AddEstimateAssumptions < ActiveRecord::Migration[8.1]
  def change
    add_column :bid_revisions, :profit_pct, :decimal, precision: 18, scale: 4, default: "0", null: false
    add_column :bid_revisions, :tax_pct, :decimal, precision: 18, scale: 4, default: "0", null: false
    add_column :bid_summaries, :profit_total, :decimal, precision: 18, scale: 2, default: "0", null: false
  end
end
