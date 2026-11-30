# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Identities
      class Create < Cascalho::Action
        include Deps[save: "operations.identities.save"]

        def handle(request, response)
          result = save.(user_id: current_user(request).id, params: request.params.to_h.except(:id))
          render response, {identity: public_fields(unwrap(request, response, result))}, status: 201
        end
      end
    end
  end
end
