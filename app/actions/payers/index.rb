# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Payers
      class Index < Cascalho::Action
        include Deps["repos.payer_repo"]

        def handle(request, response)
          render response, {payers: payer_repo.all(current_user(request).id).map { payer_json(_1) }}
        end
      end
    end
  end
end
