# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Invoices
      class Pdf < Cascalho::Action
        include Deps["repos.invoice_repo"]

        def handle(request, response)
          pdf = invoice_repo.pdf(current_user(request).id, request.params[:id])
          not_found(request, response) unless pdf
          response.headers["Content-Type"] = "application/pdf"
          response.headers["Content-Disposition"] = %(inline; filename="invoice-#{request.params[:id].to_i}.pdf")
          response.body = pdf.to_s
        end
      end
    end
  end
end
