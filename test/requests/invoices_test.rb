# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

class InvoicesTest < Hanami::Minitest::RequestTest
  def setup
    super
    sign_in
    post_json "/api/identities", identity_attributes
    @identity = json["identity"]
    post_json "/api/payers", foreign_payer_attributes
    @payer = json["payer"]
  end

  def invoice_attributes(**overrides)
    {
      identity_id: @identity["id"], payer_id: @payer["id"], due_on: "2026-12-10", currency: "USD",
      items: [
        {description: "Consulting", unit_price_cents: 15_000, quantity: 40},
        {description: "Design", unit_price_cents: 1_234_567, quantity: 1, discount_cents: 34_567}
      ],
      notes: "Thank you."
    }.merge(overrides)
  end

  def sent_params
    get "/api/invoices/#{json.dig("invoice", "id")}/pdf"
    assert_equal "application/pdf", last_response.media_type
    JSON.parse(last_response.body.delete_prefix("%PDF-fake\n"))
  end

  test "creates an invoice, numbered per identity, with its total and PDF" do
    post_json "/api/invoices", invoice_attributes
    assert_equal 201, last_response.status, last_response.body
    invoice = json["invoice"]
    assert_equal 1, invoice["number"]
    assert_equal 1_800_000, invoice["total_cents"]
    assert_equal "en-US", invoice["language"], "the payer's language"

    params = sent_params
    assert_equal "1", params["number"]
    assert_equal "USD", params["currency"]
    assert_equal "en-US", params["language"]
    assert_equal "2026-12-10", params["due_on"]
    assert_equal "Drimotta Software Ltda", params.dig("issuer", "name")
    assert_equal "12.345.678/0001-95", params.dig("issuer", "document")
    assert_includes params.dig("issuer", "logo_svg"), "<svg"
    assert_equal "EXMPBRSP", params.dig("issuer", "banking", "swift")
    assert_equal "Example Corp", params.dig("payer", "name")
    assert_equal ["Main St, 100, Suite 200", "Downtown", "Austin, Texas 78701", "US"], params.dig("payer", "address")
    assert_equal 34_567, params.dig("items", 1, "discount_cents")

    post_json "/api/invoices", invoice_attributes
    assert_equal 2, json.dig("invoice", "number")
  end

  test "every invoice starts a payment" do
    post_json "/api/invoices", invoice_attributes
    id = json.dig("invoice", "id")
    get_json "/api/payments"
    payment = json["payments"].first
    assert_equal id, payment.dig("invoice", "id")
    assert_nil payment["fiscal_statement"]
    assert_equal "missing_nfse", payment["status"]
    assert_equal "2026-12-10", payment["date"]
  end

  test "lists every problem by field" do
    post_json "/api/invoices", invoice_attributes(due_on: "", currency: "XYZ", items: [], payer_id: 999_999)
    assert_equal 422, last_response.status
    assert_equal %w[currency due_on items payer_id], json.dig("error", "fields").keys.sort
  end

  test "checks each item" do
    post_json "/api/invoices", invoice_attributes(items: [
      {description: "", unit_price_cents: -1, quantity: 0},
      {description: "Ok", unit_price_cents: 100, quantity: 1, discount_cents: 101}
    ])
    assert_equal 422, last_response.status
    assert_equal %w[items[0].description items[0].quantity items[0].unit_price_cents items[1].discount_cents],
      json.dig("error", "fields").keys.sort
  end

  test "invoice-cli's own problems come back by field" do
    post_json "/api/invoices", invoice_attributes(items: [{description: "INVALID", unit_price_cents: 1, quantity: 1}])
    assert_equal 422, last_response.status
    assert_equal ["items[0].description"], json.dig("error", "fields").keys
  end

  test "an invoice needs an identity and a payer of the same user" do
    sign_in(email: "other@example.com")
    post_json "/api/invoices", invoice_attributes
    assert_equal 422, last_response.status
    assert_equal %w[identity_id payer_id], json.dig("error", "fields").keys.sort
  end
end
