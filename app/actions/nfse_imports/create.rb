# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Actions
    module NfseImports
      # An NFS-e XML read for a new one: {identity, payer, content, amount,
      # competence, nfse_number}; see Operations::NfseImports::Create.
      class Create < Cascalho::Action
        include Deps[import: "operations.nfse_imports.create"]

        def handle(request, response)
          result = import.(user_id: current_user(request).id, xml: request.params[:xml])
          render response, unwrap(request, response, result), status: 201
        end
      end
    end
  end
end
