# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Repos
    class InvoiceRepo < Cascalho::DB::Repo
      include Owned

      # Every column but the PDF, which is read only to be downloaded.
      COLUMNS = %i[id user_id identity_id payer_id number issued_on due_on currency language
        items notes total_cents created_at updated_at].freeze

      def next_number(identity_id)
        (invoices.where(identity_id:).max(:number) || 0) + 1
      end

      def pdf(user_id, id) = invoices.where(user_id:, id: id.to_i).select(:pdf).one&.pdf

      def transaction(&) = invoices.transaction(&)

      private

      def table = invoices.select(*COLUMNS)
      def json_columns = %i[items]
    end
  end
end
