# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "dry/monads"

class Hanami::Minitest::Test
  # Provide `Success` and `Failure` for testing operation results.
  include Dry::Monads[:result]
end
