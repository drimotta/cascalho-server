# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require_relative "db/cleaning"

module TestSupport
  module DB
    def self.included(mod)
      mod.include DB::Cleaning
    end
  end
end

# Every test runs in a transaction that is rolled back afterwards.
class Hanami::Minitest::Test
  include TestSupport::DB
end
