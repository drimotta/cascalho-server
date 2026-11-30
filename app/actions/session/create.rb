# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module Session
      class Create < Cascalho::Action
        include Deps["repos.login_attempt_repo"]

        public!

        def handle(request, response)
          email = request.params[:email].to_s
          fail_with(request, response, 429, :too_many_attempts) if login_attempt_repo.locked?(email)

          user = user_repo.authenticate(email, request.params[:password])
          unless user
            login_attempt_repo.record_failure(email)
            fail_with(request, response, 401, :invalid_credentials)
          end

          login_attempt_repo.clear(email)
          response.session[:user_id] = user.id
          render response, {user: {email: user.email}}
        end
      end
    end
  end
end
