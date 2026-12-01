# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

class IdentitiesTest < Hanami::Minitest::RequestTest
  test "creates, lists, shows and updates identities, by name" do
    sign_in
    post_json "/api/identities", identity_attributes(name: "Zeta Ltda")
    assert_equal 201, last_response.status, last_response.body
    zeta = json["identity"]
    assert_equal "12345678000195", zeta["document"], "kept as digits"
    assert_equal "cnpj", zeta["document_kind"]
    assert_equal "0001", zeta.dig("banking", "branch")

    post_json "/api/identities", identity_attributes(name: "Alfa Ltda", document: "11.222.333/0001-81")
    assert_equal 201, last_response.status, last_response.body

    get_json "/api/identities"
    assert_equal ["Alfa Ltda", "Zeta Ltda"], json["identities"].map { _1["name"] }

    patch_json "/api/identities/#{zeta["id"]}", {municipal_registration: "111"}
    assert_equal 200, last_response.status, last_response.body
    get_json "/api/identities/#{zeta["id"]}"
    assert_equal "111", json.dig("identity", "municipal_registration")
    assert_equal "Zeta Ltda", json.dig("identity", "name")
  end

  test "lists every problem, by field, in the client's language" do
    sign_in
    post_json "/api/identities",
      identity_attributes(name: "", document: "12.345.678/0001-00", municipality_code: "31", simples_nacional: "9"),
      {"Accept-Language" => "en-US"}
    assert_equal 422, last_response.status
    assert_equal "invalid", json.dig("error", "code")
    fields = json.dig("error", "fields")
    assert_equal ["document", "municipality_code", "name", "simples_nacional"], fields.keys.sort
    assert_equal "required", fields["name"].first["code"]
    assert_equal "invalid_cnpj", fields["document"].first["code"]
    assert_equal "This CNPJ is not valid.", fields["document"].first["message"]
  end

  test "a CNPJ identity needs its municipal registration" do
    sign_in
    post_json "/api/identities", identity_attributes(municipal_registration: "")
    assert_equal 422, last_response.status
    assert_equal ["municipal_registration"], json.dig("error", "fields").keys
  end

  test "the logo is cleaned of scripts and outside references" do
    sign_in
    dirty = "<svg xmlns='http://www.w3.org/2000/svg' onload='alert(1)'><script>alert(2)</script>" \
            "<a href='javascript:alert(3)'><rect width='10' height='10' onclick='x()'/></a>" \
            "<image href='https://evil.example/x.png'/><foreignObject><p>hi</p></foreignObject>" \
            "<circle r='4' fill='red' style='fill:url(https://evil.example/x)'/></svg>"
    post_json "/api/identities", identity_attributes(logo_svg: dirty)
    assert_equal 201, last_response.status, last_response.body
    logo = json.dig("identity", "logo_svg")
    %w[onload script javascript onclick evil foreignObject <image].each { refute_includes logo, _1 }
    assert_includes logo, "<rect"
    assert_includes logo, "<circle"

    post_json "/api/identities", identity_attributes(logo_svg: "<html>not svg</html>")
    assert_equal "invalid_svg", json.dig("error", "fields", "logo_svg", 0, "code")
  end

  test "an identity belongs to its user" do
    sign_in(email: "other@example.com")
    post_json "/api/identities", identity_attributes
    id = json.dig("identity", "id")
    delete_json "/api/session"

    sign_in(email: "adriana@example.com")
    get_json "/api/identities/#{id}"
    assert_equal 404, last_response.status
    patch_json "/api/identities/#{id}", {name: "Mine now"}
    assert_equal 404, last_response.status
    get_json "/api/identities"
    assert_empty json["identities"]
  end

  # Anexo I E0166: a ME/EPP (opSimpNac 3) says how it settles its taxes
  # (regApTribSN); E0163/E0164: no one else does.
  test "keeps the tax regime: how a ME/EPP settles its taxes, and the special regime" do
    sign_in
    post_json "/api/identities", identity_attributes(simples_nacional: "3", simples_settlement: "2", special_regime: "9")
    assert_equal 201, last_response.status, last_response.body
    assert_equal %w[3 2 9], json["identity"].values_at("simples_nacional", "simples_settlement", "special_regime")

    post_json "/api/identities", identity_attributes(document: "11.222.333/0001-81", simples_nacional: "3")
    assert_equal 422, last_response.status
    assert_equal ["simples_settlement"], json.dig("error", "fields").keys

    post_json "/api/identities", identity_attributes(document: "11.222.333/0001-81", simples_nacional: "1", simples_settlement: "2")
    assert_equal 201, last_response.status, last_response.body
    assert_nil json.dig("identity", "simples_settlement"), "only a ME/EPP settles through the Simples"
  end
end
