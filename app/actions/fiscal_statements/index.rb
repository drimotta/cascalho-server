# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      # Newest first, without their documents: for the reuse dropdown.
      class Index < Cascalho::Action
        include Deps["repos.fiscal_statement_repo", "repos.payer_repo"]

        def handle(request, response)
          user_id = current_user(request).id
          payers = payer_repo.all(user_id).to_h { [_1[:id], _1.slice(:id, :name)] }
          statements = fiscal_statement_repo.all(user_id, order: Sequel.desc(:id)).map do
            statement_json(_1).merge(payer: payers[_1[:payer_id]])
          end
          render response, {fiscal_statements: statements}
        end
      end
    end
  end
end
