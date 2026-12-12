# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      # PUT .../danfse: a DANFSe fetched after the NFS-e, as danfse_pdf_b64.
      class AttachDanfse < Cascalho::Action
        include Deps[attach: "operations.fiscal_statements.attach_danfse"]

        def handle(request, response)
          result = attach.(user_id: current_user(request).id, id: request.params[:id],
            danfse_pdf_b64: request.params[:danfse_pdf_b64])
          render response, {fiscal_statement: statement_json(unwrap(request, response, result))}
        end
      end
    end
  end
end
