# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "bcrypt"

module Cascalho
  module Repos
    class UserRepo < Cascalho::DB::Repo
      def self.normalize(email) = email.to_s.strip.downcase

      def create(email:, password:)
        users.changeset(:create, {
          email: self.class.normalize(email),
          password_digest: BCrypt::Password.create(password),
          created_at: Time.now
        }).commit
      end

      def find(id) = users.by_pk(id).one

      def change_password(id, password)
        users.by_pk(id).changeset(:update, password_digest: BCrypt::Password.create(password)).commit
      end

      def by_email(email) = users.where(email: self.class.normalize(email)).one

      # The user with this email and password, or nil. The password is
      # checked against a dummy hash when the email is unknown, so both
      # cases take the same time.
      def authenticate(email, password)
        user = by_email(email)
        digest = BCrypt::Password.new(user ? user.password_digest : DUMMY)
        user if digest.is_password?(password.to_s) && user
      end

      DUMMY = BCrypt::Password.create("not a password").to_s.freeze
    end
  end
end
