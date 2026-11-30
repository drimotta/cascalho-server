# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Invoices
      class Create < Cascalho::Action
        include Deps[create: "operations.invoices.create"]

        def handle(request, response)
          result = create.(user_id: current_user(request).id, params: request.params.to_h)
          render response, {invoice: public_fields(unwrap(request, response, result))}, status: 201
        end
      end
    end
  end
end
