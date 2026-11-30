# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

class SessionTest < Hanami::Minitest::RequestTest
  test "signs in, shows who is signed in and signs out" do
    create_user
    post_json "/api/session", {email: "Adriana@example.com", password: PASSWORD}
    assert_equal 200, last_response.status
    assert_equal "adriana@example.com", json.dig("user", "email")

    get_json "/api/session"
    assert_equal 200, last_response.status
    assert_equal "adriana@example.com", json.dig("user", "email")

    delete_json "/api/session"
    assert_equal 204, last_response.status
    get_json "/api/session"
    assert_equal 401, last_response.status
  end

  test "a wrong password and an unknown email get the same answer" do
    create_user
    post_json "/api/session", {email: "adriana@example.com", password: "wrong password"}
    wrong_password = [last_response.status, last_response.body]
    post_json "/api/session", {email: "nobody@example.com", password: PASSWORD}
    unknown_email = [last_response.status, last_response.body]
    assert_equal 401, wrong_password.first
    assert_equal wrong_password, unknown_email
  end

  test "messages follow Accept-Language, in Portuguese by default" do
    post_json "/api/session", {email: "x@example.com", password: "y"}
    assert_equal "E-mail ou senha inválidos.", json.dig("error", "message")
    assert_equal "invalid_credentials", json.dig("error", "code")
    post_json "/api/session", {email: "x@example.com", password: "y"}, {"Accept-Language" => "en-US,en;q=0.8"}
    assert_equal "Invalid email or password.", json.dig("error", "message")
    post_json "/api/session", {email: "x@example.com", password: "y"}, {"Accept-Language" => "es-419"}
    assert_equal "Correo o contraseña no válidos.", json.dig("error", "message")
  end

  test "too many failed attempts lock the email out for a while, right password or not" do
    create_user
    5.times { post_json "/api/session", {email: "adriana@example.com", password: "wrong password"} }
    post_json "/api/session", {email: "adriana@example.com", password: PASSWORD}
    assert_equal 429, last_response.status
    assert_equal "too_many_attempts", json.dig("error", "code")
  end

  test "the API only takes JSON" do
    post "/api/session", "email=a&password=b", {"CONTENT_TYPE" => "application/x-www-form-urlencoded"}
    assert_equal 415, last_response.status
  end

  test "everything else needs a session" do
    get_json "/api/identities"
    assert_equal 401, last_response.status
    assert_equal "unauthenticated", json.dig("error", "code")
  end
end
