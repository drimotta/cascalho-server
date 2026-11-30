# frozen_string_literal: true

require "json"

module Cascalho
  module Repos
    # Identities as plain hashes, with their JSON columns decoded. Every
    # query is scoped to a user.
    class IdentityRepo < Cascalho::DB::Repo
      JSON_COLUMNS = %i[address banking].freeze

      def all(user_id)
        identities.where(user_id:).order(:name).to_a.map { decode(_1) }
      end

      def find(user_id, id)
        row = identities.where(user_id:, id: id.to_i).one
        row && decode(row)
      end

      def create(user_id, attributes)
        now = Time.now
        row = identities.changeset(:create, encode(attributes).merge(user_id:, created_at: now, updated_at: now)).commit
        decode(row)
      end

      def update(user_id, id, attributes)
        identities.where(user_id:, id: id.to_i).update(encode(attributes).merge(updated_at: Time.now))
        find(user_id, id)
      end

      private

      def encode(attributes)
        attributes.to_h { |k, v| [k, JSON_COLUMNS.include?(k) ? JSON.generate(v) : v] }
      end

      def decode(row)
        h = row.to_h
        JSON_COLUMNS.each { |c| h[c] = JSON.parse(h[c]) }
        h
      end
    end
  end
end
