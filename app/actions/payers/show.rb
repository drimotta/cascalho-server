# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Payers
      class Show < Cascalho::Action
        include Deps["repos.payer_repo"]

        def handle(request, response)
          payer = payer_repo.find(current_user(request).id, request.params[:id])
          not_found(request, response) unless payer
          render response, {payer: payer_json(payer)}
        end
      end
    end
  end
end
