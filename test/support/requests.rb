# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "json"

class Hanami::Minitest::RequestTest
  PASSWORD = "correct horse battery"

  def json_request(method, path, body = nil, headers = {})
    env = {"CONTENT_TYPE" => "application/json", "HTTP_ACCEPT" => "application/json"}
    headers.each { |k, v| env["HTTP_#{k.upcase.tr("-", "_")}"] = v }
    send(method, path, body.nil? ? nil : JSON.generate(body), env)
  end

  %i[get post put patch delete].each do |m|
    define_method(:"#{m}_json") { |path, body = nil, headers = {}| json_request(m, path, body, headers) }
  end

  def json
    JSON.parse(last_response.body)
  end

  def create_user(email: "adriana@example.com", password: PASSWORD)
    Hanami.app["operations.users.create"].call(email:, password:).value!
  end

  # Signs in as a new user and returns it.
  def sign_in(email: "adriana@example.com")
    user = create_user(email:)
    post_json "/api/session", {email:, password: PASSWORD}
    assert_equal 200, last_response.status, last_response.body
    user
  end
end
