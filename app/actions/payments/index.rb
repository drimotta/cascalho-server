# frozen_string_literal: true

module Cascalho
  module Actions
    module Payments
      class Index < Cascalho::Action
        include Deps["queries.payments"]

        def handle(request, response)
          render response, {payments: payments.list(current_user(request).id)}
        end
      end
    end
  end
end
