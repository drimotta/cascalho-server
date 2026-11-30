# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Identities
      class Index < Cascalho::Action
        include Deps["repos.identity_repo"]

        def handle(request, response)
          list = identity_repo.all(current_user(request).id).map { public_fields(_1) }
          render response, {identities: list}
        end
      end
    end
  end
end
