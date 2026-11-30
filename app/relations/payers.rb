# frozen_string_literal: true

module Cascalho
  module Relations
    class Payers < Cascalho::DB::Relation
      schema :payers, infer: true
    end
  end
end
