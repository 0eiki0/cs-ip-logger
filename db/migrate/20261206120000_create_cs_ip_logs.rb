# frozen_string_literal: true

class CreateCsIpLogs < ActiveRecord::Migration[7.0]
  def change
    create_table :cs_ip_logs do |t|
      t.integer :user_id, null: false
      t.inet :ip_address, null: false
      t.datetime :first_seen_at, null: false
      t.datetime :last_seen_at, null: false
    end

    add_index :cs_ip_logs, %i[user_id ip_address], unique: true
    add_index :cs_ip_logs, :ip_address
    add_index :cs_ip_logs, :last_seen_at
  end
end
