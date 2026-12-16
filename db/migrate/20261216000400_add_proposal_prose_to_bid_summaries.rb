# frozen_string_literal: true

class AddProposalProseToBidSummaries < ActiveRecord::Migration[8.1]
  def change
    change_table :bid_summaries, bulk: true do |t|
      t.text :proposal_inclusions
      t.text :proposal_exclusions
      t.text :proposal_clarifications
    end
  end
end
