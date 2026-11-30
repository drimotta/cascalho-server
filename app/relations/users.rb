# frozen_string_literal: true

module Cascalho
  module Relations
    class Users < Cascalho::DB::Relation
      schema :users, infer: true
    end
  end
end
