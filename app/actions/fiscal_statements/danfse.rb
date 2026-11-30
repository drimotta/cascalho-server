# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      # The DANFSe the agent fetched, as a PDF.
      class Danfse < Cascalho::Action
        include Deps["repos.fiscal_statement_repo"]

        def handle(request, response)
          pdf = fiscal_statement_repo.document(current_user(request).id, request.params[:id], :danfse_pdf)
          not_found(request, response) unless pdf
          response.headers["Content-Type"] = "application/pdf"
          response.headers["Content-Disposition"] = %(inline; filename="danfse-#{request.params[:id].to_i}.pdf")
          response.body = pdf.to_s
        end
      end
    end
  end
end
