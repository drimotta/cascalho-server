# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Identities
      class Show < Cascalho::Action
        include Deps["repos.identity_repo"]

        def handle(request, response)
          identity = identity_repo.find(current_user(request).id, request.params[:id])
          not_found(request, response) unless identity
          render response, {identity: public_fields(identity)}
        end
      end
    end
  end
end
