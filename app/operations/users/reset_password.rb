# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Operations
    module Users
      # Sets a new password for an existing user, with bin/cascalho on the
      # server (there is no self-service reset).
      class ResetPassword < Cascalho::Operation
        include Deps["repos.user_repo", "repos.login_attempt_repo"]

        def call(email:, password:)
          user = step check(user_repo.by_email(email), password.to_s)
          login_attempt_repo.clear(user.email)
          user_repo.change_password(user.id, password)
        end

        private

        def check(user, password)
          return Failure(:no_such_user) unless user
          return Failure(:password_too_short) if password.length < Create::MIN_PASSWORD

          Success(user)
        end
      end
    end
  end
end
