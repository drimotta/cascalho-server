# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module FiscalStatements
      class Create < Cascalho::Action
        include Deps[create: "operations.fiscal_statements.create"]

        def handle(request, response)
          result = create.(user_id: current_user(request).id, params: request.params.to_h)
          render response, {fiscal_statement: statement_json(unwrap(request, response, result))}, status: 201
        end
      end
    end
  end
end
