# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Payments
      # Joins a payment with only an invoice and one with only an NFS-e.
      class Combine < Cascalho::Action
        include Deps["queries.payments", combine: "operations.payments.combine"]

        def handle(request, response)
          user_id = current_user(request).id
          result = combine.(user_id:, id: request.params[:id], other_id: request.params[:payment_id])
          render response, {payment: payments.find(user_id, unwrap(request, response, result)[:id])}
        end
      end
    end
  end
end
