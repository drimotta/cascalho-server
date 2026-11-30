# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Payments
      # Filtered by month ("2026-11"), identity_id, payer_id and status; an
      # empty filter is no filter.
      class Index < Cascalho::Action
        include Deps["queries.payments"]

        def handle(request, response)
          filters = request.params.to_h.slice(:month, :identity_id, :payer_id, :status)
            .reject { |_, v| v.to_s.empty? }
          errors = FieldErrors.new
          errors.add(:month, :invalid_date) if filters[:month] && !filters[:month].match?(/\A\d{4}-(0[1-9]|1[0-2])\z/)
          errors.add(:status, :invalid_option) if filters[:status] && !Queries::Payments::STATUSES.include?(filters[:status])
          invalid(request, response, errors.to_h) unless errors.empty?
          render response, {payments: payments.list(current_user(request).id, **filters)}
        end
      end
    end
  end
end
