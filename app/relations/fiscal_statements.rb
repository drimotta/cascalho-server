# frozen_string_literal: true

module Cascalho
  module Relations
    class FiscalStatements < Cascalho::DB::Relation
      schema :fiscal_statements, infer: true
    end
  end
end
