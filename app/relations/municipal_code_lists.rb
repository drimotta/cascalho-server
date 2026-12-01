# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Relations
    class MunicipalCodeLists < Cascalho::DB::Relation
      schema :municipal_code_lists, infer: true
    end
  end
end
