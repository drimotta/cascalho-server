# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

ROM::SQL.migration do
  change do
    # A DPS and what became of it: built, sent to the agent, then
    # authorized (with its NFS-e), rejected or unknown.
    create_table :fiscal_statements do
      primary_key :id
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      foreign_key :identity_id, :identities, null: false
      foreign_key :payer_id, :payers, null: false
      foreign_key :reused_from_id, :fiscal_statements
      column :environment, String, null: false
      # serie is the year and n_dps MMDDHHmmSS of a second no other DPS of
      # the identity has taken.
      column :serie, String, null: false
      column :n_dps, String, null: false
      column :dps_id, String, null: false, unique: true
      column :status, String, null: false
      column :competence, Date, null: false
      # As in the DPS: "5500.00".
      column :amount, String, null: false
      column :description, String, text: true
      # JSON: the DPS content the server sent to libnfse.
      column :content, String, text: true, null: false
      column :unsigned_xml, String, text: true, null: false
      column :signed_xml, String, text: true
      column :chave_acesso, String
      column :nfse_number, Integer
      column :nfse_xml, String, text: true
      column :danfse_pdf, File
      # JSON: the RFB's reasons for a rejection.
      column :messages, String, text: true
      column :created_at, DateTime, null: false
      column :updated_at, DateTime, null: false
      index [:identity_id, :serie, :n_dps], unique: true
      index :user_id
    end
  end
end
