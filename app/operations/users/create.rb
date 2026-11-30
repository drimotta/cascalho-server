# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Operations
    module Users
      # Creates a user. There is no sign-up: users are created with
      # bin/cascalho on the server.
      class Create < Cascalho::Operation
        include Deps["repos.user_repo"]

        MIN_PASSWORD = 12
        EMAIL = /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/

        def call(email:, password:)
          email = step check(Repos::UserRepo.normalize(email), password.to_s)
          user_repo.create(email:, password:)
        end

        private

        def check(email, password)
          return Failure(:invalid_email) unless email.match?(EMAIL)
          return Failure(:password_too_short) if password.length < MIN_PASSWORD
          return Failure(:email_taken) if user_repo.by_email(email)

          Success(email)
        end
      end
    end
  end
end
