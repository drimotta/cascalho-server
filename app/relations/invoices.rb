# frozen_string_literal: true

module Cascalho
  module Relations
    class Invoices < Cascalho::DB::Relation
      schema :invoices, infer: true
    end
  end
end
