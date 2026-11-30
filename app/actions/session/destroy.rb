# frozen_string_literal: true

module Cascalho
  module Actions
    module Session
      class Destroy < Cascalho::Action
        public!

        def handle(_request, response)
          response.session.clear
          response.status = 204
          response.body = ""
        end
      end
    end
  end
end
