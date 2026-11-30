# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Relations
    class Invoices < Cascalho::DB::Relation
      schema :invoices, infer: true
    end
  end
end
