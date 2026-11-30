# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

ROM::SQL.migration do
  change do
    create_table :users do
      primary_key :id
      column :email, String, null: false, unique: true
      column :password_digest, String, null: false
      column :created_at, DateTime, null: false
    end

    create_table :login_attempts do
      primary_key :id
      column :email, String, null: false
      column :created_at, DateTime, null: false
      index [:email, :created_at]
    end
  end
end
