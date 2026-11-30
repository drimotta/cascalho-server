# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      # The NFS-e XML the RFB issued.
      class Nfse < Cascalho::Action
        include Deps["repos.fiscal_statement_repo"]

        def handle(request, response)
          xml = fiscal_statement_repo.document(current_user(request).id, request.params[:id], :nfse_xml)
          not_found(request, response) unless xml
          response.headers["Content-Type"] = "application/xml"
          response.headers["Content-Disposition"] = %(attachment; filename="nfse-#{request.params[:id].to_i}.xml")
          response.body = xml
        end
      end
    end
  end
end
