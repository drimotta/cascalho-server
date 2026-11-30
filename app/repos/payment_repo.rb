# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Repos
    class PaymentRepo < Cascalho::DB::Repo
      include Owned

      def for_invoice(user_id, invoice_id) = payments.where(user_id:, invoice_id:).one&.to_h

      # Takes a statement out of its payment, and drops a payment left empty.
      def detach_statement(fiscal_statement_id)
        payments.where(fiscal_statement_id:).update(fiscal_statement_id: nil, updated_at: Time.now)
        payments.where(fiscal_statement_id: nil, invoice_id: nil).delete
      end

      def delete(user_id, id) = payments.where(user_id:, id: id.to_i).delete

      def transaction(&) = payments.transaction(&)

      private

      def table = payments
    end
  end
end
