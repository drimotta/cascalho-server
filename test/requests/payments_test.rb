# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

class PaymentsTest < Hanami::Minitest::RequestTest
  def setup
    super
    sign_in
    post_json "/api/identities", identity_attributes
    @identity = json["identity"]
    post_json "/api/payers", foreign_payer_attributes
    @payer = json["payer"]
    Cascalho::Brasilia.freeze(Time.new(2026, 11, 30, 12, 0, 0, "-03:00"))
  end

  def teardown
    Cascalho::Brasilia.unfreeze
    super
  end

  def invoice(due_on: "2026-12-10", payer: @payer)
    post_json "/api/invoices", {identity_id: @identity["id"], payer_id: payer["id"], due_on:, currency: "USD",
                                items: [{description: "Consulting", unit_price_cents: 550_000, quantity: 1}]}
    assert_equal 201, last_response.status, last_response.body
    json["invoice"]
  end

  def statement(competence: "2026-11-01", payer: @payer, **extra)
    content = JSON.parse(TEST_ROOT.join("fixtures/dps-content.json").read).except("prest", "toma", "cLocEmi", "dCompet")
    content["valores"].delete("vServPrest")
    post_json "/api/fiscal_statements", {identity_id: @identity["id"], payer_id: payer["id"], competence:,
                                         amount: "5500.00", content:, **extra}
    assert_equal 201, last_response.status, last_response.body
    json["fiscal_statement"]
  end

  def payments(query = "")
    get_json "/api/payments#{query}"
    assert_equal 200, last_response.status, last_response.body
    json["payments"]
  end

  def payment_of(invoice: nil, statement: nil)
    payments.find { |p| (invoice && p.dig("invoice", "id") == invoice["id"]) || (statement && p.dig("fiscal_statement", "id") == statement["id"]) }
  end

  test "newest first, by the invoice's due date, else the competence" do
    invoice(due_on: "2026-10-05")
    statement(competence: "2026-11-01")
    invoice(due_on: "2026-12-10")
    assert_equal %w[2026-12-10 2026-11-01 2026-10-05], payments.map { _1["date"] }
  end

  test "filters by month, payer, identity and status" do
    post_json "/api/payers", brazilian_payer_attributes
    other_payer = json["payer"]
    invoice(due_on: "2026-12-10")
    statement(competence: "2026-11-01")
    lone = invoice(due_on: "2026-11-20", payer: other_payer)

    assert_equal %w[2026-11-01 2026-11-20].sort, payments("?month=2026-11").map { _1["date"] }.sort
    assert_equal [lone["id"]], payments("?payer_id=#{other_payer["id"]}").map { _1.dig("invoice", "id") }
    assert_equal 3, payments("?identity_id=#{@identity["id"]}").size
    assert_equal [], payments("?identity_id=999999")
    assert_equal ["missing_invoice"], payments("?status=missing_invoice").map { _1["status"] }
    assert_equal 2, payments("?status=missing_nfse&month=").size
    assert_equal [lone["id"]], payments("?status=missing_nfse&month=2026-11").map { _1.dig("invoice", "id") }

    get_json "/api/payments?month=November&status=paid"
    assert_equal 422, last_response.status
    assert_equal %w[month status], json.dig("error", "fields").keys.sort
  end

  test "combines a lone invoice with a lone statement" do
    lone_invoice = invoice
    lone_statement = statement
    target = payment_of(invoice: lone_invoice)
    other = payment_of(statement: lone_statement)

    post_json "/api/payments/#{target["id"]}/combine", {payment_id: other["id"]}
    assert_equal 200, last_response.status, last_response.body
    combined = json["payment"]
    assert_equal "complete", combined["status"]
    assert_equal lone_invoice["id"], combined.dig("invoice", "id")
    assert_equal lone_statement["id"], combined.dig("fiscal_statement", "id")
    assert_equal [combined["id"]], payments.map { _1["id"] }
  end

  test "combines only two halves of the same parties" do
    first = payment_of(invoice: invoice)
    second = payment_of(invoice: invoice)
    post_json "/api/payments/#{first["id"]}/combine", {payment_id: second["id"]}
    assert_equal 422, last_response.status
    assert_equal "not_halves", json.dig("error", "fields", "payment_id", 0, "code")

    post_json "/api/payers", brazilian_payer_attributes
    other = payment_of(statement: statement(payer: json["payer"]))
    post_json "/api/payments/#{first["id"]}/combine", {payment_id: other["id"]}
    assert_equal "other_parties", json.dig("error", "fields", "payment_id", 0, "code")

    post_json "/api/payments/#{first["id"]}/combine", {payment_id: 999_999}
    assert_equal "not_found", json.dig("error", "fields", "payment_id", 0, "code")
  end

  test "shows a payment's details" do
    linked_invoice = invoice
    linked = statement(invoice_id: linked_invoice["id"])
    id = payment_of(invoice: linked_invoice)["id"]
    get_json "/api/payments/#{id}"
    assert_equal 200, last_response.status
    payment = json["payment"]
    assert_equal "complete", payment["status"]
    assert_equal "Consulting", payment.dig("invoice", "items", 0, "description")
    assert_equal linked["dps_id"], payment.dig("fiscal_statement", "dps_id")
    assert_equal false, payment.dig("fiscal_statement", "danfse"), "the page links a DANFSe only when stored"
    assert_equal "Example Corp", payment.dig("payer", "name")
    get_json "/api/payments/999999"
    assert_equal 404, last_response.status
  end

  test "an unknown API path is a JSON 404" do
    get_json "/api/nothing-here"
    assert_equal 404, last_response.status
    assert_equal "not_found", json.dig("error", "code")
  end
end
