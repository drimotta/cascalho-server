# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

class UsersCreateTest < Hanami::Minitest::Test
  def create = Hanami.app["operations.users.create"]
  def users = Hanami.app["repos.user_repo"]

  test "creates a user with a normalized email and a hashed password" do
    user = create.(email: "  Adriana@Example.COM ", password: "correct horse battery").value!
    assert_equal "adriana@example.com", user.email
    refute_includes user.password_digest, "correct horse"
    assert users.authenticate("ADRIANA@example.com", "correct horse battery")
    assert_nil users.authenticate("adriana@example.com", "wrong")
    assert_nil users.authenticate("nobody@example.com", "correct horse battery")
  end

  test "refuses short passwords, bad emails and taken emails" do
    assert_equal Failure(:password_too_short), create.(email: "a@example.com", password: "short")
    assert_equal Failure(:invalid_email), create.(email: "not an email", password: "correct horse battery")
    create.(email: "a@example.com", password: "correct horse battery")
    assert_equal Failure(:email_taken), create.(email: "A@example.com", password: "correct horse battery")
  end
end
