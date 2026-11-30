# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

# Statements created at the same moment still get distinct DPS numbers.
class CreateConcurrentlyTest < Hanami::Minitest::Test
  # The threads use their own connections, so they must see committed rows.
  db_cleaning_with_truncation!

  def teardown
    Cascalho::Brasilia.unfreeze
    super
  end

  test "numbers stay unique under concurrent requests" do
    user = Hanami.app["operations.users.create"].call(email: "adriana@example.com", password: "correct horse battery").value!
    identity = Hanami.app["operations.identities.save"].call(user_id: user.id, params: identity_attributes).value!
    payer = Hanami.app["operations.payers.save"].call(user_id: user.id, params: foreign_payer_attributes).value!
    content = JSON.parse(TEST_ROOT.join("fixtures/dps-content.json").read).except("prest", "toma", "cLocEmi", "dCompet")
    content["valores"].delete("vServPrest")
    params = {identity_id: identity[:id], payer_id: payer[:id], competence: "2026-11-01", amount: "5500.00", content:}
    Cascalho::Brasilia.freeze(Time.new(2026, 11, 30, 12, 0, 0, "-03:00"))

    create = Hanami.app["operations.fiscal_statements.create"]
    results = 8.times.map { Thread.new { create.call(user_id: user.id, params:) } }.map(&:value)

    assert results.all?(&:success?), results.reject(&:success?).inspect
    numbers = results.map { _1.value![:n_dps] }
    assert_equal 8, numbers.uniq.size
    assert_equal (0..7).map { format("11301200%02d", _1) }, numbers.sort
  end
end
