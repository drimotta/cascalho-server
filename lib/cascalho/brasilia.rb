# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "date"

module Cascalho
  # Dates as they are in Brasília (UTC-3, no daylight saving since 2019).
  # Tests can stop the clock with freeze.
  module Brasilia
    OFFSET = "-03:00"

    module_function

    def now = (@frozen || Time.now).getlocal(OFFSET)
    def today = now.to_date

    def freeze(time) = @frozen = time
    def unfreeze = @frozen = nil
    def frozen? = !@frozen.nil?
  end
end
