# SPDX-License-Identifier: AGPL-3.0-only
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
