# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

class FiscalStatementsTest < Hanami::Minitest::RequestTest
  NOW = Time.new(2026, 11, 30, 12, 0, 0, "-03:00")

  def setup
    super
    sign_in
    post_json "/api/identities", identity_attributes
    @identity = json["identity"]
    post_json "/api/payers", foreign_payer_attributes
    @payer = json["payer"]
  end

  def teardown
    Cascalho::Brasilia.unfreeze
    super
  end

  # The DPS fields the form asks for: everything in nfse-cli's example
  # input except what the server takes from the identity and the payer.
  def dps_content
    content = JSON.parse(TEST_ROOT.join("fixtures/dps-content.json").read)
    content.except("prest", "toma", "cLocEmi", "dCompet").tap { _1["valores"].delete("vServPrest") }
  end

  def statement_attributes(**overrides)
    {identity_id: @identity["id"], payer_id: @payer["id"], competence: "2026-11-01",
     amount: "5500.00", content: dps_content}.merge(overrides)
  end

  def create_statement(**overrides)
    Cascalho::Brasilia.freeze(NOW) unless Cascalho::Brasilia.frozen?
    post_json "/api/fiscal_statements", statement_attributes(**overrides)
    assert_equal 201, last_response.status, last_response.body
    json["fiscal_statement"]
  end

  # What the RFB gives back for a DPS: the NFS-e wrapping it.
  def nfse_for(statement, number: 12, extra: "")
    key = "3106200212345678000195000000000001226110000000017"
    dps = statement["xml"].sub(/\A<\?xml[^>]*\?>/, "")
    xml = %(<?xml version="1.0" encoding="utf-8"?><NFSe versao="1.01" xmlns="http://www.sped.fazenda.gov.br/nfse">) +
      %(<infNFSe Id="NFS#{key}"><nNFSe>#{number}</nNFSe>#{extra}<cStat>100</cStat>#{dps}</infNFSe></NFSe>)
    [key, xml]
  end

  def record(statement, body)
    post_json "/api/fiscal_statements/#{statement["id"]}/outcome", body
  end

  test "the form reads the DPS layout and what the server fills in" do
    get_json "/api/dps_schema"
    assert_equal 200, last_response.status
    assert_equal "staging", json["environment"]
    assert_equal "infDPS", json.dig("infDPS", "name")
    assert_includes json["generated"], "nDPS"
    assert_includes json["filled"], "prest"
    assert_includes json["filled"], "valores/vServPrest/vServ"
  end

  test "builds the DPS from the identity, the payer, the amount and the date" do
    statement = create_statement
    assert_equal "built", statement["status"]
    assert_equal "2026", statement["serie"]
    assert_equal "1130120000", statement["n_dps"]
    assert_equal "DPS310620021234567800019502026000001130120000", statement["dps_id"]
    xml = statement["xml"]
    assert_includes xml, "<dhEmi>2026-11-30T12:00:00-03:00</dhEmi>"
    assert_includes xml, "<prest><CNPJ>12345678000195</CNPJ><IM>9876543001</IM>"
    assert_includes xml, "<toma><cNaoNIF>2</cNaoNIF><xNome>Example Corp</xNome>"
    assert_includes xml, "<email>ap@example.com</email>"
    assert_includes xml, "<dCompet>2026-11-01</dCompet>"
    assert_includes xml, "<vServ>5500.00</vServ>"
    # The preview shows what the DPS itself says.
    assert_equal "Example Corp", statement.dig("summary", "taker_name")
    assert_equal "5500.00", statement.dig("summary", "amount")
    assert_equal "Software engineering", statement.dig("summary", "description")
  end

  test "amount and date are always asked for" do
    post_json "/api/fiscal_statements", statement_attributes(amount: "", competence: nil)
    assert_equal 422, last_response.status
    assert_equal %w[amount competence], json.dig("error", "fields").keys.sort
    post_json "/api/fiscal_statements", statement_attributes(amount: "10.001", competence: "2026-13-01")
    assert_equal %w[amount competence], json.dig("error", "fields").keys.sort
  end

  test "the library's objection to the content comes back on the content field" do
    content = dps_content
    content["serv"].delete("cServ")
    post_json "/api/fiscal_statements", statement_attributes(content:)
    assert_equal 422, last_response.status
    problem = json.dig("error", "fields", "content", 0)
    assert_equal "dps", problem["code"]
    assert_match(/cServ/, problem["message"])
  end

  test "numbers move to the next second when the second is taken" do
    first = create_statement
    second = create_statement
    assert_equal "1130120000", first["n_dps"]
    assert_equal "1130120001", second["n_dps"]
    assert_includes second["xml"], "<dhEmi>2026-11-30T12:00:00-03:00</dhEmi>"
  end

  test "reuses an earlier statement, but never its amount or date" do
    earlier = create_statement
    record(earlier, status: "authorized", **nfse_for(earlier).then { {chave_acesso: _1, nfse_xml: _2} })
    post_json "/api/fiscal_statements", {identity_id: @identity["id"], payer_id: @payer["id"],
                                         reuse_id: earlier["id"], competence: "2026-12-01", amount: "6000.00"}
    assert_equal 201, last_response.status, last_response.body
    xml = json.dig("fiscal_statement", "xml")
    assert_includes xml, "<xDescServ>Software engineering</xDescServ>"
    assert_includes xml, "<dCompet>2026-12-01</dCompet>"
    assert_includes xml, "<vServ>6000.00</vServ>"
  end

  test "a reused statement for another payer takes the new payer whole" do
    earlier = create_statement
    post_json "/api/payers", brazilian_payer_attributes
    payer = json["payer"]
    content = {"serv" => {"comExt" => nil}, "valores" => {"trib" => {"tribMun" => {"tribISSQN" => 1, "cPaisResult" => nil}}}}
    statement = create_statement(payer_id: payer["id"], reuse_id: earlier["id"], content:)
    toma = statement["xml"][%r{<toma>.*</toma>}]
    assert_includes toma, "<CNPJ>11222333000181</CNPJ>"
    refute_includes toma, "cNaoNIF"
    refute_includes toma, "ap@example.com"
    refute_includes toma, "endExt"
  end

  test "a statement starts a payment, or joins its invoice's" do
    alone = create_statement
    post_json "/api/invoices", {identity_id: @identity["id"], payer_id: @payer["id"], due_on: "2026-12-10",
                                currency: "USD", items: [{description: "Consulting", unit_price_cents: 550_000, quantity: 1}]}
    invoice = json["invoice"]
    linked = create_statement(invoice_id: invoice["id"])

    get_json "/api/payments"
    payments = json["payments"]
    assert_equal 2, payments.size
    complete = payments.find { _1.dig("invoice", "id") == invoice["id"] }
    assert_equal "complete", complete["status"]
    assert_equal linked["id"], complete.dig("fiscal_statement", "id")
    single = payments.find { _1.dig("fiscal_statement", "id") == alone["id"] }
    assert_equal "missing_invoice", single["status"]
    assert_equal "2026-11-01", single["date"], "the competence when there is no invoice"
  end

  test "an invoice takes one statement, of its own identity and payer" do
    post_json "/api/invoices", {identity_id: @identity["id"], payer_id: @payer["id"], due_on: "2026-12-10",
                                currency: "USD", items: [{description: "Consulting", unit_price_cents: 550_000, quantity: 1}]}
    invoice = json["invoice"]
    create_statement(invoice_id: invoice["id"])
    post_json "/api/fiscal_statements", statement_attributes(invoice_id: invoice["id"])
    assert_equal 422, last_response.status
    assert_equal "taken", json.dig("error", "fields", "invoice_id", 0, "code")

    post_json "/api/payers", brazilian_payer_attributes
    post_json "/api/fiscal_statements", statement_attributes(payer_id: json.dig("payer", "id"), invoice_id: invoice["id"])
    assert_equal "other_payment", json.dig("error", "fields", "invoice_id", 0, "code")
  end

  test "records the agent's outcome: sent, then authorized with the NFS-e" do
    statement = create_statement
    record(statement, status: "sent")
    assert_equal 200, last_response.status, last_response.body
    assert_equal "sent", json.dig("fiscal_statement", "status")

    key, nfse = nfse_for(statement)
    danfse = "%PDF-1.4 danfse"
    record(statement, status: "authorized", chave_acesso: key, nfse_xml: nfse, danfse_pdf_b64: [danfse].pack("m0"))
    assert_equal 200, last_response.status, last_response.body
    settled = json["fiscal_statement"]
    assert_equal "authorized", settled["status"]
    assert_equal key, settled["chave_acesso"]
    assert_equal 12, settled["nfse_number"]

    get "/api/fiscal_statements/#{statement["id"]}/danfse"
    assert_equal "application/pdf", last_response.media_type
    assert_equal danfse, last_response.body
    get "/api/fiscal_statements/#{statement["id"]}/nfse"
    assert_equal "application/xml", last_response.media_type
    assert_equal nfse, last_response.body
  end

  test "a statement says whether its DANFSe is stored" do
    statement = create_statement
    refute json.dig("fiscal_statement", "danfse")
    key, nfse = nfse_for(statement)
    record(statement, status: "authorized", chave_acesso: key, nfse_xml: nfse)
    assert_equal false, json.dig("fiscal_statement", "danfse"), "the agent could not fetch it"

    other = create_statement
    key, nfse = nfse_for(other)
    record(other, status: "authorized", chave_acesso: key, nfse_xml: nfse, danfse_pdf_b64: ["%PDF-1.4"].pack("m0"))
    assert_equal true, json.dig("fiscal_statement", "danfse")

    get_json "/api/fiscal_statements/#{statement["id"]}"
    assert_equal false, json.dig("fiscal_statement", "danfse")
    get_json "/api/fiscal_statements"
    assert_equal({statement["id"] => false, other["id"] => true},
      json["fiscal_statements"].to_h { [_1["id"], _1["danfse"]] })
  end

  test "a DANFSe the agent could not fetch is attached later" do
    statement = create_statement
    get_json "/api/fiscal_statements/#{statement["id"]}/danfse"
    assert_equal 404, last_response.status
    assert_equal "no_danfse", json.dig("error", "code"), "the statement exists, its PDF does not"
    put_json "/api/fiscal_statements/#{statement["id"]}/danfse", {danfse_pdf_b64: ["%PDF-1.4"].pack("m0")}
    assert_equal 409, last_response.status, "only an authorized statement has a DANFSe"
    assert_equal "not_authorized", json.dig("error", "code")

    key, nfse = nfse_for(statement)
    record(statement, status: "authorized", chave_acesso: key, nfse_xml: nfse)
    put_json "/api/fiscal_statements/#{statement["id"]}/danfse", {danfse_pdf_b64: ["<html>"].pack("m0")}
    assert_equal 422, last_response.status
    assert_equal "invalid_option", json.dig("error", "fields", "danfse_pdf_b64", 0, "code")
    put_json "/api/fiscal_statements/#{statement["id"]}/danfse", {}
    assert_equal "required", json.dig("error", "fields", "danfse_pdf_b64", 0, "code")

    danfse = "%PDF-1.4 later"
    put_json "/api/fiscal_statements/#{statement["id"]}/danfse", {danfse_pdf_b64: [danfse].pack("m0")}
    assert_equal 200, last_response.status, last_response.body
    assert_equal true, json.dig("fiscal_statement", "danfse")
    assert_equal "authorized", json.dig("fiscal_statement", "status")
    get "/api/fiscal_statements/#{statement["id"]}/danfse"
    assert_equal "application/pdf", last_response.media_type
    assert_equal danfse, last_response.body

    put_json "/api/fiscal_statements/999999/danfse", {danfse_pdf_b64: [danfse].pack("m0")}
    assert_equal 404, last_response.status
  end

  test "an NFS-e must be the one for this DPS" do
    statement = create_statement
    other = create_statement
    key, nfse = nfse_for(other)
    record(statement, status: "authorized", chave_acesso: key, nfse_xml: nfse)
    assert_equal 422, last_response.status
    assert_equal "other_dps", json.dig("error", "fields", "nfse_xml", 0, "code")
    record(statement, status: "authorized", chave_acesso: "1" * 50, nfse_xml: nfse_for(statement)[1])
    assert_equal "other_key", json.dig("error", "fields", "chave_acesso", 0, "code")
    record(statement, status: "authorized")
    assert_equal %w[chave_acesso nfse_xml], json.dig("error", "fields").keys.sort
  end

  test "a rejection keeps the RFB's reasons and frees the invoice" do
    post_json "/api/invoices", {identity_id: @identity["id"], payer_id: @payer["id"], due_on: "2026-12-10",
                                currency: "USD", items: [{description: "Consulting", unit_price_cents: 550_000, quantity: 1}]}
    invoice = json["invoice"]
    statement = create_statement(invoice_id: invoice["id"])
    record(statement, status: "rejected", messages: ["E0014 duplicated DPS"])
    assert_equal ["E0014 duplicated DPS"], json.dig("fiscal_statement", "messages")

    get_json "/api/payments"
    assert_equal ["missing_nfse"], json["payments"].map { _1["status"] }
    create_statement(invoice_id: invoice["id"])
  end

  test "an unknown outcome blocks a new DPS for the identity until it is settled" do
    statement = create_statement
    record(statement, status: "unknown", signed_xml: statement["xml"].sub("</DPS>", "<Signature/></DPS>"))
    assert_equal "unknown", json.dig("fiscal_statement", "status")

    post_json "/api/fiscal_statements", statement_attributes
    assert_equal 409, last_response.status
    assert_equal "outcome_pending", json.dig("error", "code")
    assert_equal statement["dps_id"], json.dig("error", "dps_id")

    key, nfse = nfse_for(statement)
    record(statement, status: "authorized", chave_acesso: key, nfse_xml: nfse)
    create_statement
  end

  test "a settled statement stays settled" do
    statement = create_statement
    record(statement, status: "rejected", messages: ["E0001"])
    record(statement, status: "sent")
    assert_equal 409, last_response.status
    assert_equal "already_settled", json.dig("error", "code")
    record(statement, status: "lost")
    assert_equal 409, last_response.status
  end

  test "a signed DPS must be this DPS" do
    statement = create_statement
    record(statement, status: "unknown", signed_xml: "<DPS><infDPS Id=\"DPS1\"/></DPS>")
    assert_equal "other_dps", json.dig("error", "fields", "signed_xml", 0, "code")
  end

  test "a statement not yet signed can be discarded, and its payment with it" do
    statement = create_statement
    delete_json "/api/fiscal_statements/#{statement["id"]}"
    assert_equal 204, last_response.status, last_response.body
    get_json "/api/fiscal_statements/#{statement["id"]}"
    assert_equal 404, last_response.status
    get_json "/api/payments"
    assert_equal [], json["payments"]
  end

  test "discarding a statement linked to an invoice keeps the invoice's payment" do
    post_json "/api/invoices", {identity_id: @identity["id"], payer_id: @payer["id"], due_on: "2026-12-10",
                                currency: "USD", items: [{description: "Consulting", unit_price_cents: 550_000, quantity: 1}]}
    invoice = json["invoice"]
    statement = create_statement(invoice_id: invoice["id"])
    delete_json "/api/fiscal_statements/#{statement["id"]}"
    assert_equal 204, last_response.status
    get_json "/api/payments"
    assert_equal [["missing_nfse", invoice["id"]]], json["payments"].map { [_1["status"], _1.dig("invoice", "id")] }
  end

  test "a statement handed to the agent cannot be discarded" do
    statement = create_statement
    record(statement, status: "sent")
    delete_json "/api/fiscal_statements/#{statement["id"]}"
    assert_equal 409, last_response.status
    assert_equal "not_discardable", json.dig("error", "code")
    delete_json "/api/fiscal_statements/999999"
    assert_equal 404, last_response.status
  end

  test "lists and shows only the user's own statements" do
    statement = create_statement
    get_json "/api/fiscal_statements"
    listed = json["fiscal_statements"]
    assert_equal [statement["id"]], listed.map { _1["id"] }
    assert_equal "Example Corp", listed.first.dig("payer", "name")
    refute listed.first.key?("xml"), "the list leaves the documents out"

    delete "/api/session"
    sign_in(email: "other@example.com")
    get_json "/api/fiscal_statements/#{statement["id"]}"
    assert_equal 404, last_response.status
    record(statement, status: "sent")
    assert_equal 404, last_response.status
  end

  # cServ of the fixture with another cTribNac and cTribMun.
  def service(c_trib_nac, c_trib_mun)
    serv = dps_content["serv"]
    serv["cServ"] = serv["cServ"].merge("cTribNac" => c_trib_nac, "cTribMun" => c_trib_mun)
    {content: dps_content.merge("serv" => serv)}
  end

  def authorize(statement, x_trib_mun: nil, loc_incid: "3106200")
    extra = "<cLocIncid>#{loc_incid}</cLocIncid>" + (x_trib_mun ? "<xTribMun>#{x_trib_mun}</xTribMun>" : "")
    key, xml = nfse_for(statement, extra:)
    record(statement, status: "authorized", chave_acesso: key, nfse_xml: xml)
    assert_equal 200, last_response.status, last_response.body
  end

  test "remembers the municipal service codes an identity's NFS-e took, newest first, named by the municipality" do
    authorize(create_statement(**service("010101", "001")), x_trib_mun: "Desenvolvimento de software")
    authorize(create_statement(**service("010101", "002")), x_trib_mun: "Licenciamento &amp; suporte")
    authorize(create_statement(**service("010101", "001")), x_trib_mun: "Desenvolvimento de software sob encomenda")
    authorize(create_statement(**service("010201", "007")))
    record(create_statement(**service("010101", "009")), status: "rejected", messages: ["E0314"])
    create_statement(**service("010101", "008"))
    post_json "/api/identities", identity_attributes(name: "Outra", document: "11.222.333/0001-81")
    authorize(create_statement(identity_id: json.dig("identity", "id"), **service("010101", "005")))

    get_json "/api/municipal_service_codes?identity_id=#{@identity["id"]}&c_trib_nac=010101"
    assert_equal 200, last_response.status, last_response.body
    assert_equal [
      {"code" => "001", "description" => "Desenvolvimento de software sob encomenda", "municipality_code" => "3106200", "rate" => nil},
      {"code" => "002", "description" => "Licenciamento & suporte", "municipality_code" => "3106200", "rate" => nil}
    ], json["municipal_service_codes"]

    get_json "/api/municipal_service_codes?identity_id=#{@identity["id"]}&c_trib_nac=010201"
    assert_equal [{"code" => "007", "description" => nil, "municipality_code" => "3106200", "rate" => nil}], json["municipal_service_codes"]
  end

  test "municipal service codes need the identity and the national code" do
    get_json "/api/municipal_service_codes?identity_id=#{@identity["id"]}"
    assert_equal 422, last_response.status
    assert_equal %w[c_trib_nac], json.dig("error", "fields").keys
  end

  test "the DPS carries the identity's tax regime, its settlement only for a ME/EPP" do
    patch_json "/api/identities/#{@identity["id"]}", {simples_nacional: "3", simples_settlement: "1"}
    assert_equal 200, last_response.status, last_response.body
    xml = create_statement["xml"]
    assert_includes xml, "<regTrib><opSimpNac>3</opSimpNac><regApTribSN>1</regApTribSN><regEspTrib>0</regEspTrib></regTrib>"
    patch_json "/api/identities/#{@identity["id"]}", {simples_nacional: "1"}
    refute_includes create_statement["xml"], "regApTribSN"
  end

  test "keeps a municipality's codes found on ADN, and offers them with those used before" do
    authorize(create_statement(**service("010101", "001")), x_trib_mun: "Desenvolvimento de software")
    post_json "/api/municipal_code_lists", {municipality: "3106200", c_trib_nac: "010101",
      agreement: {"aderenteEmissorNacional" => 1},
      codes: [{code: "001", rate: 5.0, incidence: "SIM"}, {code: "003", rate: 2.0, incidence: "SIM"}]}
    assert_equal 200, last_response.status, last_response.body

    get_json "/api/municipal_service_codes?identity_id=#{@identity["id"]}&c_trib_nac=010101&municipality=3106200"
    assert_equal [
      {"code" => "001", "description" => "Desenvolvimento de software", "municipality_code" => "3106200", "rate" => 5.0},
      {"code" => "003", "description" => nil, "municipality_code" => "3106200", "rate" => 2.0}
    ], json["municipal_service_codes"]
    assert_equal({"aderenteEmissorNacional" => 1}, json.dig("adn", "agreement"))
    assert_equal false, json.dig("adn", "stale")

    # ADN's list needs no identity.
    get_json "/api/municipal_service_codes?c_trib_nac=010101&municipality=3106200"
    assert_equal %w[001 003], json["municipal_service_codes"].map { _1["code"] }

    # Another municipality's list is its own.
    get_json "/api/municipal_service_codes?identity_id=#{@identity["id"]}&c_trib_nac=010101&municipality=3550308"
    assert_equal ["001"], json["municipal_service_codes"].map { _1["code"] }
    assert_nil json["adn"]
  end

  test "a list from ADN is stale after 30 days, and refused when malformed" do
    post_json "/api/municipal_code_lists", {municipality: "3106200", c_trib_nac: "010101", codes: []}
    Cascalho::Brasilia.freeze(Time.now + (31 * 86_400))
    get_json "/api/municipal_service_codes?identity_id=#{@identity["id"]}&c_trib_nac=010101&municipality=3106200"
    assert_equal true, json.dig("adn", "stale")
    post_json "/api/municipal_code_lists", {municipality: "31", c_trib_nac: "010101", codes: [{code: "1"}]}
    assert_equal 422, last_response.status
    assert_equal %w[codes municipality], json.dig("error", "fields").keys.sort
  end
end
