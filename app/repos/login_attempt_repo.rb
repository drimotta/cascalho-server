# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Repos
    # Failed logins per email, to slow down password guessing.
    class LoginAttemptRepo < Cascalho::DB::Repo
      LIMIT = 5
      WINDOW = 15 * 60

      def record_failure(email)
        login_attempts.changeset(:create, {email: UserRepo.normalize(email), created_at: Time.now}).commit
      end

      def locked?(email, now: Time.now)
        login_attempts
          .where(email: UserRepo.normalize(email))
          .where { created_at > now - WINDOW }
          .count >= LIMIT
      end

      def clear(email)
        login_attempts.where(email: UserRepo.normalize(email)).delete
      end
    end
  end
end
