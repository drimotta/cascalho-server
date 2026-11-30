# SPDX-License-Identifier: AGPL-3.0-only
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
