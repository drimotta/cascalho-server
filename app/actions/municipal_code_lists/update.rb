# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module MunicipalCodeLists
      # Keeps a municipality's codes under a cTribNac as the agent found them
      # on ADN: {municipality, c_trib_nac, codes: [{code, rate, ...}],
      # agreement}.
      class Update < Cascalho::Action
        include Deps["repos.municipal_code_list_repo"]

        FIELDS = %w[code rate incidence valid_from valid_to].freeze

        def handle(request, response)
          p = request.params.to_h.transform_keys(&:to_sym)
          codes = Array(p[:codes]).map { _1.to_h.transform_keys(&:to_s).slice(*FIELDS) }
          errors = FieldErrors.new
          errors.add(:municipality, :invalid_municipality) unless p[:municipality].to_s.match?(/\A\d{7}\z/)
          errors.add(:c_trib_nac, :invalid_option) unless p[:c_trib_nac].to_s.match?(/\A\d{6}\z/)
          errors.add(:codes, :invalid_option) unless p[:codes].is_a?(Array) && codes.all? { _1["code"].to_s.match?(/\A\d{3}\z/) }
          invalid(request, response, errors.to_h) unless errors.empty?
          agreement = p[:agreement].is_a?(Hash) ? p[:agreement].to_h : nil
          list = municipal_code_list_repo.put(current_user(request).id, p[:municipality], p[:c_trib_nac],
            codes:, agreement:, fetched_at: Brasilia.now)
          render response, {municipal_code_list: list.slice(:municipality_code, :c_trib_nac, :codes, :agreement)
            .merge(fetched_at: list[:fetched_at].iso8601)}
        end
      end
    end
  end
end
