# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"
require "tmpdir"

# The params the server sends are the ones the real invoice-cli takes. It is
# built from ../invoice-cli, or taken from REAL_INVOICE_CLI; without either
# (or without Go) the test skips.
class InvoiceRendererTest < Hanami::Minitest::Test
  def self.binary
    @binary ||= ENV["REAL_INVOICE_CLI"] || begin
      source = File.expand_path("../invoice-cli", Hanami.app.root)
      out = File.join(Dir.mktmpdir, "invoice")
      ok = File.directory?(source) && system("go", "build", "-o", out, "./cmd/invoice", chdir: source,
        out: File::NULL, err: File::NULL)
      ok ? out : :missing
    rescue Errno::ENOENT
      :missing
    end
  end

  def renderer
    skip "invoice-cli not available (no ../invoice-cli or no Go)" if self.class.binary == :missing
    Cascalho::InvoiceRenderer.new(binary: self.class.binary)
  end

  def params(items: [{"description" => "Consulting", "unit_price_cents" => 15_000, "quantity" => 40, "discount_cents" => 0}])
    identity = identity_attributes.merge(id: 1, document: "12345678000195", banking: identity_attributes[:banking].transform_keys(&:to_s))
    invoice = {number: 7, issued_on: Date.new(2026, 11, 30), due_on: Date.new(2026, 12, 10),
               currency: "BRL", language: "pt-BR", items:, notes: ""}
    Cascalho::InvoiceParams.build(identity:, payer: foreign_payer_attributes, invoice:)
  end

  test "invoice-cli takes the server's params and gives the same PDF each time" do
    r = renderer
    first = r.call(params)
    assert first.start_with?("%PDF-")
    assert_equal first, r.call(params)
  end

  test "invoice-cli's problems come back by field" do
    error = assert_raises(Cascalho::InvoiceRenderer::Invalid) do
      renderer.call(params(items: [{"description" => "", "unit_price_cents" => 1, "quantity" => 1}]))
    end
    assert_equal ["items[0].description"], error.fields.keys
  end
end
