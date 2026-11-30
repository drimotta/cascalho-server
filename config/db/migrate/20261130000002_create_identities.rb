# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

ROM::SQL.migration do
  change do
    create_table :identities do
      primary_key :id
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      column :name, String, null: false
      # JSON: the address lines printed on invoices.
      column :address, String, text: true, null: false, default: "[]"
      # Digits only; document_kind is "cnpj" (or "cpf", later).
      column :document, String, null: false
      column :document_kind, String, null: false
      # Inscrição municipal and the IBGE code of the municipality.
      column :municipal_registration, String
      column :municipality_code, String, null: false
      # regTrib of the DPS: opSimpNac and regEspTrib.
      column :simples_nacional, String, null: false
      column :special_regime, String, null: false, default: "0"
      column :logo_svg, String, text: true
      # JSON: holder, location, bank, bank_address, swift, iban, routing,
      # branch, account.
      column :banking, String, text: true, null: false, default: "{}"
      column :created_at, DateTime, null: false
      column :updated_at, DateTime, null: false
      index :user_id
    end
  end
end
