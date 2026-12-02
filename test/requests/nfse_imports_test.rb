# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

# An NFS-e XML (as the Emissor Nacional downloads it) read for a new one:
# its DPS fields, and the identity and payer it names, created when new.
# test/fixtures/nfse-import.xml is made up: no real company or person.
class NfseImportsTest < Hanami::Minitest::RequestTest
  XML = TEST_ROOT.join("fixtures/nfse-import.xml").read(encoding: "UTF-8")

  def setup
    super
    sign_in
  end

  def import(xml = XML)
    post_json "/api/nfse_imports", {xml:}
  end

  test "reads the DPS fields that carry over, without what each NFS-e has anew" do
    import
    assert_equal 201, last_response.status, last_response.body
    assert_equal "1234.56", json["amount"]
    assert_equal "2026-10-01", json["competence"]
    assert_equal "7", json["nfse_number"]
    assert_equal({
      "tpEmit" => "1",
      "serv" => {
        "locPrest" => {"cLocPrestacao" => "3106200"},
        "cServ" => {"cTribNac" => "010101", "cTribMun" => "001",
                    "xDescServ" => "Desenvolvimento de software & consultoria", "cNBS" => "115011000"},
        # (No vServMoeda: produção restrita's layout has none.)
        "comExt" => {"mdPrestacao" => "4", "vincPrest" => "0", "tpMoeda" => "840",
                     "mecAFComexP" => "01", "mecAFComexT" => "01", "movTempBens" => "1", "mdic" => "1"}
      },
      "valores" => {"trib" => {
        "tribMun" => {"tribISSQN" => "3", "cPaisResult" => "US", "tpRetISSQN" => "1"},
        "totTrib" => {"vTotTrib" => {"vTotTribFed" => "0.00", "vTotTribEst" => "0.00", "vTotTribMun" => "0.00"}}
      }},
      # The fixture is production's layout; the tests run in produção
      # restrita's, which keeps these elsewhere.
      "finNFSe" => "0", "indDest" => "0",
      "IBSCBS" => {"indFinal" => "0", "cIndOp" => "100502",
                   "valores" => {"trib" => {"CST" => "000", "cClassTrib" => "000001"}}}
    }, json["content"])
  end

  test "creates the identity and the payer it names when there are none" do
    import
    assert_equal true, json.dig("identity", "created")
    assert_equal true, json.dig("payer", "created")

    get_json "/api/identities/#{json.dig("identity", "id")}"
    identity = json["identity"]
    assert_equal "EMPRESA FICTICIA DE SOFTWARE LTDA", identity["name"]
    assert_equal "11444777000161", identity["document"]
    assert_equal "9988776001", identity["municipal_registration"]
    assert_equal "3106200", identity["municipality_code"]
    assert_equal ["RUA DAS FLORES, 100", "CENTRO", "Belo Horizonte, MG", "30110-000"], identity["address"]
    assert_equal ["1", "0"], identity.values_at("simples_nacional", "special_regime")

    get_json "/api/payers"
    assert_equal 1, json["payers"].size
    payer = json["payers"].first
    assert_equal({"name" => "Acme Widgets LLC", "document_kind" => "none", "no_nif_reason" => "2", "country" => "US",
                  "postal_code" => "78701", "city" => "Austin", "state_region" => "Texas", "street" => "Congress Ave",
                  "number" => "500", "complement" => "Suite 10", "district" => "Downtown", "language" => "en-US"},
      payer.slice(*%w[name document_kind no_nif_reason country postal_code city state_region street number
        complement district language]))
  end

  test "takes the identity and payer already there, by document, else a foreign payer by name and country" do
    post_json "/api/identities", identity_attributes(name: "Meu nome de sempre", document: "11.444.777/0001-61")
    identity = json["identity"]
    post_json "/api/payers", foreign_payer_attributes(name: "ACME WIDGETS llc", city: "Dallas")
    payer = json["payer"]
    post_json "/api/payers", foreign_payer_attributes(name: "Acme Widgets LLC", country: "CA")

    import
    assert_equal 201, last_response.status, last_response.body
    assert_equal({"id" => identity["id"], "name" => "Meu nome de sempre", "created" => false}, json["identity"])
    assert_equal({"id" => payer["id"], "name" => "ACME WIDGETS llc", "created" => false}, json["payer"])

    get_json "/api/payers/#{payer["id"]}"
    assert_equal "Dallas", json.dig("payer", "city"), "an existing payer is never overwritten"
    get_json "/api/payers"
    assert_equal 2, json["payers"].size
  end

  test "a Brazilian taker is a payer with its CNPJ" do
    toma = "<toma><CNPJ>11222333000181</CNPJ><xNome>Cliente Nacional Ltda</xNome><end><endNac><cMun>3550308</cMun>" \
      "<CEP>01310100</CEP></endNac><xLgr>Av. Paulista</xLgr><nro>1000</nro><xBairro>Bela Vista</xBairro></end>" \
      "<email>contas@cliente.example</email></toma>"
    import(XML.sub(%r{<toma>.*</toma>}, toma))
    assert_equal 201, last_response.status, last_response.body
    get_json "/api/payers/#{json.dig("payer", "id")}"
    assert_equal %w[cnpj 11222333000181 BR 3550308 01310100 pt-BR contas@cliente.example],
      json["payer"].values_at(*%w[document_kind document country municipality_code postal_code language email])

    import(XML.sub(%r{<toma>.*</toma>}, toma))
    assert_equal false, json.dig("payer", "created")
  end

  test "ignores the signature and takes a DPS on its own" do
    signed = XML.sub("</infDPS>", "</infDPS><Signature xmlns=\"http://www.w3.org/2000/09/xmldsig#\"><SignedInfo/></Signature>")
    import(signed)
    assert_equal 201, last_response.status, last_response.body
    dps = XML[%r{<DPS .*</DPS>}]
    import(%(<?xml version="1.0" encoding="utf-8"?>#{dps}))
    assert_equal 201, last_response.status, last_response.body
    assert_nil json["nfse_number"]
  end

  test "creates neither when one of them cannot be created" do
    import(XML.sub("<xLgr>Congress Ave</xLgr>", ""))
    assert_equal 422, last_response.status
    assert_equal %w[street], json.dig("error", "fields").keys
    get_json "/api/identities"
    assert_empty json["identities"]
  end

  test "refuses anything but an NFS-e or DPS XML, and a file too large" do
    ["not xml at all", "<foo/>", %(<NFSe xmlns="http://example.com/other"><infDPS/></NFSe>), ""].each do |xml|
      import(xml)
      assert_equal 422, last_response.status, xml
      assert_equal "not_nfse", json.dig("error", "fields", "xml", 0, "code"), xml
    end
    import(XML + (" " * 1_048_576))
    assert_equal "too_large", json.dig("error", "fields", "xml", 0, "code")
    get_json "/api/payers"
    assert_empty json["payers"]
  end
end
