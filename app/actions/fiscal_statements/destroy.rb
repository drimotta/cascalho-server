# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      # Discards a DPS built for a preview and never handed to the agent; a
      # payment it started goes with it, an invoice's payment stays.
      class Destroy < Cascalho::Action
        include Deps["repos.fiscal_statement_repo", "repos.payment_repo"]

        def handle(request, response)
          user_id = current_user(request).id
          statement = fiscal_statement_repo.find(user_id, request.params[:id])
          not_found(request, response) unless statement
          fail_with(request, response, 409, :not_discardable) unless statement[:status] == "built"

          fiscal_statement_repo.transaction do
            payment_repo.detach_statement(statement[:id])
            fiscal_statement_repo.delete(user_id, statement[:id])
          end
          response.status = 204
          response.body = ""
        end
      end
    end
  end
end
