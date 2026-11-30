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
