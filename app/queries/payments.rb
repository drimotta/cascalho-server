# frozen_string_literal: true

module Cascalho
  module Queries
    # Payments with their halves, newest first. A payment's date is its
    # invoice's due date, else its NFS-e's competence.
    class Payments
      include Deps["repos.payment_repo", "repos.invoice_repo", "repos.identity_repo", "repos.payer_repo"]

      def list(user_id)
        identities = identity_repo.all(user_id).to_h { [_1[:id], _1] }
        payers = payer_repo.all(user_id).to_h { [_1[:id], _1] }
        invoices = invoice_repo.all(user_id, order: :id).to_h { [_1[:id], _1] }
        payment_repo.all(user_id, order: :id).map do |payment|
          invoice = invoices[payment[:invoice_id]]
          statement = nil
          {
            id: payment[:id],
            date: (invoice && invoice[:due_on])&.to_s,
            status: status(invoice, statement),
            identity: identities[payment[:identity_id]]&.slice(:id, :name),
            payer: payers[payment[:payer_id]]&.slice(:id, :name),
            invoice: invoice&.slice(:id, :number, :currency, :total_cents, :issued_on, :due_on)&.transform_values { _1.is_a?(Date) ? _1.to_s : _1 },
            fiscal_statement: statement
          }
        end.sort_by { [_1[:date].to_s, _1[:id]] }.reverse
      end

      private

      def status(invoice, statement)
        return "complete" if invoice && statement
        invoice ? "missing_nfse" : "missing_invoice"
      end
    end
  end
end
