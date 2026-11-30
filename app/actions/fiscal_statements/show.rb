# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      class Show < Cascalho::Action
        include Deps["repos.fiscal_statement_repo", "nfse"]

        def handle(request, response)
          statement = fiscal_statement_repo.with_documents(current_user(request).id, request.params[:id])
          not_found(request, response) unless statement
          render response, {fiscal_statement: statement_json(statement, nfse:)}
        end
      end
    end
  end
end
