# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

class UsersResetPasswordTest < Hanami::Minitest::Test
  def reset = Hanami.app["operations.users.reset_password"]
  def users = Hanami.app["repos.user_repo"]

  test "replaces the password of an existing user" do
    Hanami.app["operations.users.create"].(email: "adriana@example.com", password: "forgotten password")
    user = reset.(email: " Adriana@Example.com ", password: "remembered password").value!
    assert_equal "adriana@example.com", user.email
    assert users.authenticate("adriana@example.com", "remembered password")
    assert_nil users.authenticate("adriana@example.com", "forgotten password")
  end

  test "lets a user locked out by failed sign-ins in again" do
    attempts = Hanami.app["repos.login_attempt_repo"]
    Hanami.app["operations.users.create"].(email: "adriana@example.com", password: "forgotten password")
    Cascalho::Repos::LoginAttemptRepo::LIMIT.times { attempts.record_failure("adriana@example.com") }
    assert attempts.locked?("adriana@example.com")
    reset.(email: "adriana@example.com", password: "remembered password")
    refute attempts.locked?("adriana@example.com")
  end

  test "refuses an unknown user and a short password" do
    assert_equal Failure(:no_such_user), reset.(email: "nobody@example.com", password: "correct horse battery")
    Hanami.app["operations.users.create"].(email: "a@example.com", password: "correct horse battery")
    assert_equal Failure(:password_too_short), reset.(email: "a@example.com", password: "short")
    assert users.authenticate("a@example.com", "correct horse battery")
  end
end
