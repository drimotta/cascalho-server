# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

# A payer becomes the DPS taker (toma) field by field.
class TakerTest < Hanami::Minitest::Test
  test "a foreign payer without a NIF" do
    toma = Cascalho::Taker.toma(foreign_payer_attributes)
    assert_equal({
      "cNaoNIF" => "2", "xNome" => "Example Corp",
      "end" => {
        "endExt" => {"cPais" => "US", "cEndPost" => "78701", "xCidade" => "Austin", "xEstProvReg" => "Texas"},
        "xLgr" => "Main St", "nro" => "100", "xCpl" => "Suite 200", "xBairro" => "Downtown"
      },
      "email" => "ap@example.com"
    }, toma)
  end

  test "a Brazilian company" do
    toma = Cascalho::Taker.toma(brazilian_payer_attributes(document: "11222333000181", postal_code: "01310100"))
    assert_equal "11222333000181", toma["CNPJ"]
    assert_equal({"cMun" => "3550308", "CEP" => "01310100"}, toma.dig("end", "endNac"))
    refute toma["end"].key?("xCpl")
  end

  test "a foreign payer with a NIF" do
    toma = Cascalho::Taker.toma(foreign_payer_attributes(document_kind: "nif", document: "12-3456789"))
    assert_equal "12-3456789", toma["NIF"]
    refute toma.key?("cNaoNIF")
  end
end
