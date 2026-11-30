# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Session
      class Show < Cascalho::Action
        def handle(request, response)
          render response, {user: {email: current_user(request).email}}
        end
      end
    end
  end
end
