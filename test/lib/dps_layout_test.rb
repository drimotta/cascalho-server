# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

# A DPS's content moved to where another layout keeps each element: an
# NFS-e of production's layout (the IBS/CBS fields of v1.01 of
# 2026-02-09) read into produção restrita's, or the other way round.
class DpsLayoutTest < Hanami::Minitest::Test
  def schema(environment) = Hanami.app["nfse"].dps_schema(environment)["infDPS"]

  PRODUCTION = {
    "tpEmit" => "1",
    "IBSCBS" => {"finNFSe" => "0", "indFinal" => "0", "cIndOp" => "100502", "indDest" => "0",
                 "valores" => {"trib" => {"gIBSCBS" => {"CST" => "000", "cClassTrib" => "000001"}}}}
  }.freeze
  RESTRICTED = {
    "tpEmit" => "1", "finNFSe" => "0", "indDest" => "0",
    "IBSCBS" => {"indFinal" => "0", "cIndOp" => "100502",
                 "valores" => {"trib" => {"CST" => "000", "cClassTrib" => "000001"}}}
  }.freeze

  test "moves the IBS/CBS fields of production's layout to where produção restrita keeps them" do
    assert_equal RESTRICTED, Cascalho::DpsLayout.fit(PRODUCTION, schema("staging"))
  end

  test "and back" do
    assert_equal PRODUCTION, Cascalho::DpsLayout.fit(RESTRICTED, schema("production"))
  end

  test "leaves content already in the layout as it is, and drops what the layout has nowhere" do
    assert_equal RESTRICTED, Cascalho::DpsLayout.fit(RESTRICTED, schema("staging"))
    assert_equal({"tpEmit" => "1"}, Cascalho::DpsLayout.fit({"tpEmit" => "1", "xNada" => "x"}, schema("staging")))
  end

  test "moves a group whole, the recipient's included" do
    dest = {"CNPJ" => "11222333000181", "xNome" => "Destino Ltda"}
    fitted = Cascalho::DpsLayout.fit({"IBSCBS" => {"indDest" => "1", "dest" => dest}}, schema("staging"))
    assert_equal({"indDest" => "1", "dest" => dest}, fitted)
  end
end
