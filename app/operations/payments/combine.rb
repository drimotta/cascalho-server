# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Operations
    module Payments
      # Joins two halves of the same payment, for the same identity and
      # payer: the second payment is merged into the first and removed.
      class Combine < Cascalho::Operation
        include Deps["repos.payment_repo"]

        def call(user_id:, id:, other_id:)
          payment = payment_repo.find(user_id, id)
          return Failure(:not_found) unless payment

          other = step halves(payment, payment_repo.find(user_id, other_id))
          payment_repo.transaction do
            payment_repo.delete(user_id, other[:id])
            payment_repo.update(user_id, payment[:id],
              invoice_id: payment[:invoice_id] || other[:invoice_id],
              fiscal_statement_id: payment[:fiscal_statement_id] || other[:fiscal_statement_id])
          end
        end

        private

        def halves(payment, other)
          code =
            if !other then :not_found
            elsif !(half?(payment) && half?(other) && payment[:invoice_id].nil? != other[:invoice_id].nil?) then :not_halves
            elsif payment.values_at(:identity_id, :payer_id) != other.values_at(:identity_id, :payer_id) then :other_parties
            end
          code ? Failure([:invalid, FieldErrors.new.add(:payment_id, code).to_h]) : Success(other)
        end

        def half?(payment) = payment[:invoice_id].nil? != payment[:fiscal_statement_id].nil?
      end
    end
  end
end
