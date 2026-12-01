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
          errors.required(:identity_id, request.params[:identity_id])
          errors.required(:c_trib_nac, request.params[:c_trib_nac])
          invalid(request, response, errors.to_h) unless errors.empty?
          codes = municipal_service_codes.list(current_user(request).id, request.params[:identity_id], request.params[:c_trib_nac].to_s)
          render response, {municipal_service_codes: codes}
        end
      end
    end
  end
end
