# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Relations
    class Identities < Cascalho::DB::Relation
      schema :identities, infer: true
    end
  end
end
