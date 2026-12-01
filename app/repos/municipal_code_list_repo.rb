# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "json"

module Cascalho
  module Repos
    # A municipality's codes found on ADN, one list per user, municipality
    # and cTribNac.
    class MunicipalCodeListRepo < Cascalho::DB::Repo
      def find(user_id, municipality_code, c_trib_nac)
        row = municipal_code_lists.where(user_id:, municipality_code:, c_trib_nac:).one
        row && row.to_h.merge(codes: JSON.parse(row[:codes]), agreement: row[:agreement] && JSON.parse(row[:agreement]))
      end

      def put(user_id, municipality_code, c_trib_nac, codes:, agreement:, fetched_at:)
        key = {user_id:, municipality_code:, c_trib_nac:}
        attributes = {codes: JSON.generate(codes), agreement: agreement && JSON.generate(agreement), fetched_at:}
        existing = municipal_code_lists.where(key)
        existing.one ? existing.update(attributes) : municipal_code_lists.insert(key.merge(attributes))
        find(user_id, municipality_code, c_trib_nac)
      end
    end
  end
end
