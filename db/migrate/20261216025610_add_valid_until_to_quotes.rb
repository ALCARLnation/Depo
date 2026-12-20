# frozen_string_literal: true

class AddValidUntilToQuotes < ActiveRecord::Migration[8.1]
  def change
    add_column :quotes, :valid_until, :date
  end
end
