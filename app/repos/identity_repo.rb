# frozen_string_literal: true

module Cascalho
  module Repos
    class IdentityRepo < Cascalho::DB::Repo
      include Owned

      private

      def table = identities
      def json_columns = %i[address banking]
    end
  end
end
