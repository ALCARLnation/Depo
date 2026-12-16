# frozen_string_literal: true

class AddOtpToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.string :otp_secret
      t.datetime :otp_enabled_at
    end
  end
end
