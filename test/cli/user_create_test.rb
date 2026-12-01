# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"
require "open3"

class UserCreateCLITest < Hanami::Minitest::Test
  db_cleaning_with_truncation!

  def cascalho(*args, stdin:)
    Open3.capture3({"HANAMI_ENV" => "test"}, "bin/cascalho", *args, stdin_data: stdin, chdir: Hanami.app.root.to_s)
  end

  test "creates a user with the password read from stdin" do
    out, err, status = cascalho("user", "create", "Adriana@Example.com", stdin: "correct horse battery\n")
    assert status.success?, err
    assert_match "adriana@example.com", out
    assert Hanami.app["repos.user_repo"].authenticate("adriana@example.com", "correct horse battery")
  end

  test "explains why it cannot create a user" do
    _, err, status = cascalho("user", "create", "a@example.com", stdin: "short\n")
    refute status.success?
    assert_match "12", err

    cascalho("user", "create", "a@example.com", stdin: "correct horse battery\n")
    _, err, status = cascalho("user", "create", "a@example.com", stdin: "correct horse battery\n")
    refute status.success?
    assert_match "already", err
  end

  test "resets an existing user's password" do
    cascalho("user", "create", "adriana@example.com", stdin: "forgotten password\n")
    out, err, status = cascalho("user", "reset-password", "Adriana@Example.com", stdin: "remembered password\n")
    assert status.success?, err
    assert_match "adriana@example.com", out
    assert Hanami.app["repos.user_repo"].authenticate("adriana@example.com", "remembered password")

    _, err, status = cascalho("user", "reset-password", "nobody@example.com", stdin: "remembered password\n")
    refute status.success?
    assert_match "no user", err
  end

  test "shows its usage" do
    _, err, status = cascalho("frobnicate", stdin: "")
    refute status.success?
    assert_match "user create EMAIL", err
    assert_match "user reset-password EMAIL", err
  end
end
