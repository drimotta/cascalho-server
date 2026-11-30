# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Relations
    class Payers < Cascalho::DB::Relation
      schema :payers, infer: true
    end
  end
end
