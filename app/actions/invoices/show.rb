# frozen_string_literal: true

module Cascalho
  module Actions
    module Invoices
      class Show < Cascalho::Action
        include Deps["repos.invoice_repo"]

        def handle(request, response)
          invoice = invoice_repo.find(current_user(request).id, request.params[:id])
          not_found(request, response) unless invoice
          render response, {invoice: public_fields(invoice)}
        end
      end
    end
  end
end
