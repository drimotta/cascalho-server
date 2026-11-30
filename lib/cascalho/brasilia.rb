# frozen_string_literal: true

require "date"

module Cascalho
  # Dates as they are in Brasília (UTC-3, no daylight saving since 2019).
  module Brasilia
    OFFSET = "-03:00"

    module_function

    def now = Time.now.getlocal(OFFSET)
    def today = now.to_date
  end
end
