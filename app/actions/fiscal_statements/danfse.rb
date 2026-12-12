# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      # The DANFSe the agent fetched, as a PDF. A statement without one is
      # a 404 of its own, no_danfse: the agent's fetch from ADN failed, or
      # the NFS-e is not authorized.
      class Danfse < Cascalho::Action
        include Deps["repos.fiscal_statement_repo"]

        def handle(request, response)
          user_id = current_user(request).id
          pdf = fiscal_statement_repo.document(user_id, request.params[:id], :danfse_pdf)
          unless pdf
            not_found(request, response) unless fiscal_statement_repo.find(user_id, request.params[:id])
            fail_with(request, response, 404, :no_danfse)
          end
          response.headers["Content-Type"] = "application/pdf"
          response.headers["Content-Disposition"] = %(inline; filename="danfse-#{request.params[:id].to_i}.pdf")
          response.body = pdf.to_s
        end
      end
    end
  end
end
