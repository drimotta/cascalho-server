# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"
require "open3"
require "tmpdir"

# The server builds the same DPS, byte for byte, as nfse-cli does from the
# same input. nfse-cli is built from ../nfse-cli, or taken from
# REAL_NFSE_CLI; without either (or without cargo) the test skips.
class DpsMatchesNfseCliTest < Hanami::Minitest::RequestTest
  def self.binary
    @binary ||= ENV["REAL_NFSE_CLI"] || begin
      source = File.expand_path("../nfse-cli", Hanami.app.root)
      ok = File.directory?(source) && system("cargo", "build", "--quiet", chdir: source, out: File::NULL, err: File::NULL)
      ok ? File.join(source, "target/debug/nfse") : :missing
    rescue Errno::ENOENT
      :missing
    end
  end

  def teardown
    Cascalho::Brasilia.unfreeze
    super
  end

  test "the server's DPS is nfse-cli's for the same input" do
    skip "nfse-cli not available (no ../nfse-cli or no cargo)" if self.class.binary == :missing

    # nfse-cli's example, with the payer's email the server always sends.
    input = JSON.parse(TEST_ROOT.join("fixtures/dps-content.json").read)
    input["toma"]["email"] = "ap@example.com"
    cli_xml, err, status = Dir.mktmpdir do |dir|
      Open3.capture3(self.class.binary, "--dry-run", stdin_data: JSON.generate(input), chdir: dir)
    end
    assert status.success?, err

    emitted = cli_xml[%r{<dhEmi>([^<]+)</dhEmi>}, 1]
    Cascalho::Brasilia.freeze(Time.iso8601(emitted))
    sign_in
    post_json "/api/identities", identity_attributes
    identity = json["identity"]
    post_json "/api/payers", foreign_payer_attributes
    payer = json["payer"]
    content = input.except("prest", "toma", "cLocEmi", "dCompet").tap { _1["valores"].delete("vServPrest") }
    post_json "/api/fiscal_statements", {identity_id: identity["id"], payer_id: payer["id"],
                                         competence: input["dCompet"], amount: "5500.00", content:}
    assert_equal 201, last_response.status, last_response.body
    assert_equal cli_xml.chomp, json.dig("fiscal_statement", "xml"), "nfse-cli ends its output with a newline"
  end
end
