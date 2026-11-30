# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

ROM::SQL.migration do
  change do
    create_table :invoices do
      primary_key :id
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      foreign_key :identity_id, :identities, null: false
      foreign_key :payer_id, :payers, null: false
      # Numbered per identity, from 1.
      column :number, Integer, null: false
      column :issued_on, Date, null: false
      column :due_on, Date, null: false
      column :currency, String, null: false
      column :language, String, null: false
      # JSON: [{description, unit_price_cents, quantity, discount_cents}].
      column :items, String, text: true, null: false
      column :notes, String, text: true
      column :total_cents, Integer, null: false
      column :pdf, File, null: false
      column :created_at, DateTime, null: false
      column :updated_at, DateTime, null: false
      index [:identity_id, :number], unique: true
      index :user_id
    end

    # One invoice and one NFS-e for the same money; either may be missing.
    create_table :payments do
      primary_key :id
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      foreign_key :identity_id, :identities, null: false
      foreign_key :payer_id, :payers
      foreign_key :invoice_id, :invoices, unique: true
      column :fiscal_statement_id, Integer, unique: true
      column :created_at, DateTime, null: false
      column :updated_at, DateTime, null: false
      index :user_id
    end
  end
end
