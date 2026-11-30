# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module DpsSchema
      # The DPS layout this deployment's RFB environment accepts, so the form
      # knows which fields to ask for: libnfse's tree, the fields libnfse
      # fills in (generated) and the ones the server fills in (filled).
      class Show < Cascalho::Action
        include Deps["nfse", "settings"]

        def handle(_request, response)
          environment = settings.nfse_environment
          render response, {environment:, filled: DpsContent::FILLED}.merge(nfse.dps_schema(environment))
        end
      end
    end
  end
end
