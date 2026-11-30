# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      # What the agent reported: sent, authorized, rejected or unknown.
      class Outcome < Cascalho::Action
        include Deps[record: "operations.fiscal_statements.record"]

        def handle(request, response)
          params = request.params.to_h.except(:id)
          result = record.(user_id: current_user(request).id, id: request.params[:id], params:)
          render response, {fiscal_statement: statement_json(unwrap(request, response, result))}
        end
      end
    end
  end
end
