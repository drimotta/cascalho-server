# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Relations
    class Payments < Cascalho::DB::Relation
      schema :payments, infer: true
    end
  end
end
