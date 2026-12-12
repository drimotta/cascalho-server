# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Queries
    # Payments with their halves, newest first. A payment's date is its
    # invoice's due date, else its NFS-e's competence.
    class Payments
      include Deps["repos.payment_repo", "repos.invoice_repo", "repos.identity_repo", "repos.payer_repo",
        "repos.fiscal_statement_repo"]

      STATUSES = %w[complete missing_invoice missing_nfse].freeze

      # filters: month ("2026-11"), identity_id, payer_id, status.
      def list(user_id, month: nil, identity_id: nil, payer_id: nil, status: nil)
        rows(user_id, payment_repo.all(user_id, order: :id)).select do |p|
          (month.nil? || p[:date].to_s.start_with?("#{month}-")) &&
            (identity_id.nil? || p.dig(:identity, :id) == identity_id.to_i) &&
            (payer_id.nil? || p.dig(:payer, :id) == payer_id.to_i) &&
            (status.nil? || p[:status] == status)
        end.sort_by { [_1[:date].to_s, _1[:id]] }.reverse
      end

      # One payment with its invoice's items and its statement's documents'
      # facts, or nil.
      def find(user_id, id)
        payment = payment_repo.find(user_id, id)
        payment && rows(user_id, [payment], details: true).first
      end

      private

      def rows(user_id, payments, details: false)
        identities = identity_repo.all(user_id).to_h { [_1[:id], _1] }
        payers = payer_repo.all(user_id).to_h { [_1[:id], _1] }
        invoices = invoice_repo.all(user_id, order: :id).to_h { [_1[:id], _1] }
        statements = fiscal_statement_repo.all(user_id, order: :id).to_h { [_1[:id], _1] }
        invoice_fields = %i[id number currency total_cents issued_on due_on]
        invoice_fields += %i[language items notes] if details
        statement_fields = %i[id dps_id status competence amount nfse_number chave_acesso danfse]
        statement_fields += %i[serie n_dps description messages environment] if details
        payments.map do |payment|
          invoice = invoices[payment[:invoice_id]]
          statement = statements[payment[:fiscal_statement_id]]
          {
            id: payment[:id],
            date: (invoice ? invoice[:due_on] : statement&.dig(:competence))&.to_s,
            status: status(invoice, statement),
            identity: identities[payment[:identity_id]]&.slice(:id, :name),
            payer: payers[payment[:payer_id]]&.slice(:id, :name),
            invoice: invoice && dates(invoice.slice(*invoice_fields)),
            fiscal_statement: statement && dates(statement.slice(*statement_fields))
          }
        end
      end

      def dates(hash) = hash.transform_values { _1.is_a?(Date) ? _1.to_s : _1 }

      def status(invoice, statement)
        return "complete" if invoice && statement

        invoice ? "missing_nfse" : "missing_invoice"
      end
    end
  end
end
