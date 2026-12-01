# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module MunicipalServiceCodes
      # The cTribMun codes an identity's NFS-e took for a cTribNac: the form
      # offers them, as no API lists the codes a municipality accepts.
      class Index < Cascalho::Action
        include Deps["queries.municipal_service_codes"]

        def handle(request, response)
          errors = FieldErrors.new
          # The codes used before need the identity; ADN's, the municipality.
          errors.required(:identity_id, request.params[:identity_id]) if request.params[:municipality].to_s.empty?
          errors.required(:c_trib_nac, request.params[:c_trib_nac])
          invalid(request, response, errors.to_h) unless errors.empty?
          found = municipal_service_codes.find(current_user(request).id, request.params[:identity_id],
            request.params[:c_trib_nac].to_s, request.params[:municipality].to_s.then { _1.empty? ? nil : _1 })
          render response, {municipal_service_codes: found[:codes], adn: found[:adn]}
        end
      end
    end
  end
end
