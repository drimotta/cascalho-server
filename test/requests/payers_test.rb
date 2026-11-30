# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

class PayersTest < Hanami::Minitest::RequestTest
  test "creates foreign and Brazilian payers and lists them by name" do
    sign_in
    post_json "/api/payers", foreign_payer_attributes
    assert_equal 201, last_response.status, last_response.body
    foreign = json["payer"]
    assert_equal "en-US", foreign["language"]
    assert_equal ["Main St, 100, Suite 200", "Downtown", "Austin, Texas 78701", "US"], foreign["address_lines"]

    post_json "/api/payers", brazilian_payer_attributes
    assert_equal 201, last_response.status, last_response.body
    assert_equal "11222333000181", json.dig("payer", "document")
    assert_equal "01310100", json.dig("payer", "postal_code")

    get_json "/api/payers"
    assert_equal ["Cliente Nacional Ltda", "Example Corp"], json["payers"].map { _1["name"] }

    patch_json "/api/payers/#{foreign["id"]}", {language: "es-LA"}
    assert_equal 200, last_response.status, last_response.body
    assert_equal "es-LA", json.dig("payer", "language")
  end

  test "a Brazilian payer needs a valid document, municipality and CEP" do
    sign_in
    post_json "/api/payers", brazilian_payer_attributes(document: "123", municipality_code: "", postal_code: "1")
    assert_equal 422, last_response.status
    assert_equal %w[document municipality_code postal_code], json.dig("error", "fields").keys.sort
  end

  test "a foreign payer needs a city and cannot have a CNPJ" do
    sign_in
    post_json "/api/payers", foreign_payer_attributes(city: "", document_kind: "cnpj", document: "11.222.333/0001-81")
    assert_equal 422, last_response.status
    assert_equal %w[city document_kind], json.dig("error", "fields").keys.sort
  end

  test "the language must be one Cascalho writes invoices in" do
    sign_in
    post_json "/api/payers", foreign_payer_attributes(language: "fr-FR")
    assert_equal ["language"], json.dig("error", "fields").keys
  end

  test "payers belong to their user" do
    sign_in(email: "other@example.com")
    post_json "/api/payers", foreign_payer_attributes
    id = json.dig("payer", "id")
    delete_json "/api/session"
    sign_in
    get_json "/api/payers/#{id}"
    assert_equal 404, last_response.status
  end
end
