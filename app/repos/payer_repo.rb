# frozen_string_literal: true

module Cascalho
  module Repos
    class PayerRepo < Cascalho::DB::Repo
      include Owned

      private

      def table = payers
    end
  end
end
