# SPDX-License-Identifier: AGPL-3.0-only
# auto_register: false
# frozen_string_literal: true

require "json"

module Cascalho
  module Repos
    # Records that belong to a user, as plain hashes with their JSON
    # columns decoded. Every query is scoped to the user.
    module Owned
      def all(user_id, order: :name)
        table.where(user_id:).order(order).to_a.map { decode(_1) }
      end

      def find(user_id, id)
        row = table.where(user_id:, id: id.to_i).one
        row && decode(row)
      end

      def create(user_id, attributes)
        now = Time.now
        row = table.changeset(:create, encode(attributes).merge(user_id:, created_at: now, updated_at: now)).commit
        find(user_id, row[:id])
      end

      def update(user_id, id, attributes)
        table.where(user_id:, id: id.to_i).update(encode(attributes).merge(updated_at: Time.now))
        find(user_id, id)
      end

      private

      def json_columns = []

      def encode(attributes)
        attributes.to_h { |k, v| [k, json_columns.include?(k) ? JSON.generate(v) : v] }
      end

      def decode(row)
        h = row.to_h
        json_columns.each { |c| h[c] = h[c] && JSON.parse(h[c]) }
        h
      end
    end
  end
end
