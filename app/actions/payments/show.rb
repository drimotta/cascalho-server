# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Payments
      class Show < Cascalho::Action
        include Deps["queries.payments"]

        def handle(request, response)
          payment = payments.find(current_user(request).id, request.params[:id])
          not_found(request, response) unless payment
          render response, {payment:}
        end
      end
    end
  end
end
