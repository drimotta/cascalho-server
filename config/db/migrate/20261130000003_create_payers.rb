# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

ROM::SQL.migration do
  change do
    # Who pays: the invoice's "bill to" and the DPS taker (toma).
    create_table :payers do
      primary_key :id
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      column :name, String, null: false
      # cnpj, cpf, nif or none (then no_nif_reason is cNaoNIF: 0, 1 or 2).
      column :document_kind, String, null: false
      column :document, String
      column :no_nif_reason, String
      # ISO 3166 alpha-2; BR uses municipality_code, others city and state.
      column :country, String, null: false
      column :municipality_code, String
      column :postal_code, String
      column :city, String
      column :state_region, String
      column :street, String, null: false
      column :number, String, null: false
      column :complement, String
      column :district, String, null: false
      column :phone, String
      column :email, String
      # The language of this payer's invoices.
      column :language, String, null: false
      column :created_at, DateTime, null: false
      column :updated_at, DateTime, null: false
      index :user_id
    end
  end
end
