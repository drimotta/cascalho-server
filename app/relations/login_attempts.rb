# frozen_string_literal: true

module Cascalho
  module Relations
    class LoginAttempts < Cascalho::DB::Relation
      schema :login_attempts, infer: true
    end
  end
end
