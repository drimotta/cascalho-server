# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

ROM::SQL.migration do
  change do
    # regApTribSN: how a ME/EPP (simples_nacional 3) settles its taxes;
    # 1 all through the Simples, 2 the federal ones, 3 neither.
    add_column :identities, :simples_settlement, String

    # A municipality's codes (cTribMun) under a cTribNac, as ADN's
    # municipal parameters gave them through the agent; kept so a later
    # NFS-e needs no card to offer them.
    create_table :municipal_code_lists do
      primary_key :id
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      column :municipality_code, String, null: false
      column :c_trib_nac, String, null: false
      # JSON: [{code, rate, incidence, valid_from, valid_to}]
      column :codes, String, text: true, null: false
      # JSON: ADN's parametrosConvenio, null without an active one.
      column :agreement, String, text: true
      column :fetched_at, DateTime, null: false
      index [:user_id, :municipality_code, :c_trib_nac], unique: true
    end
  end
end
