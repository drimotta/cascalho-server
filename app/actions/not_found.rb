# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    # Any /api path without a route.
    class NotFound < Cascalho::Action
      public!

      def handle(request, response) = not_found(request, response)
    end
  end
end
