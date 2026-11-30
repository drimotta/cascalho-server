# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

# The server's libnfse, through the ffi gem: building, reading back and
# describing a DPS. No token is involved.
class NfseTest < Hanami::Minitest::Test
  def nfse = Hanami.app["nfse"]

  def content = JSON.parse(TEST_ROOT.join("fixtures/dps-content.json").read)

  def build(**overrides)
    nfse.build_dps(environment: "staging", serie: "2026", n_dps: "1130120000",
      emitted_at: "2026-11-30T12:00:00-03:00", content:, **overrides)
  end

  test "builds a DPS with the numbers given" do
    dps = build
    assert_equal "DPS310620021234567800019502026000001130120000", dps["id"]
    assert_includes dps["xml"], "<serie>2026</serie><nDPS>1130120000</nDPS>"
    assert_includes dps["xml"], "<vServ>5500.00</vServ>"
  end

  test "reads back what a person approves" do
    summary = nfse.dps_summary(build["xml"])
    assert_equal "Example Corp", summary["taker_name"]
    assert_equal "5500.00", summary["amount"]
    assert_equal "2026-11-01", summary["competence"]
  end

  test "reuses an earlier DPS with overrides" do
    earlier = build["xml"]
    dps = nfse.build_dps(environment: "staging", serie: "2026", n_dps: "1201120000",
      emitted_at: "2026-12-01T12:00:00-03:00", reuse_xml: earlier,
      content: {"dCompet" => "2026-12-01", "valores" => {"vServPrest" => {"vServ" => "6000.00"}}})
    assert_includes dps["xml"], "<dCompet>2026-12-01</dCompet>"
    assert_includes dps["xml"], "<vServ>6000.00</vServ>"
    assert_includes dps["xml"], "<xNome>Example Corp</xNome>"
  end

  test "bad content raises with the library's message" do
    c = content
    c["serv"].delete("cServ")
    error = assert_raises(Cascalho::Nfse::Invalid) { build(content: c) }
    assert_match(/cServ/, error.message)
  end

  test "describes the layout of an environment" do
    schema = nfse.dps_schema("staging")
    assert_equal "infDPS", schema.dig("infDPS", "name")
    assert_includes schema["generated"], "nDPS"
  end
end
