# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  class Routes < Hanami::Routes
    scope "api" do
      post "/session", to: "session.create"
      get "/session", to: "session.show"
      delete "/session", to: "session.destroy"

      get "/identities", to: "identities.index"
      post "/identities", to: "identities.create"
      get "/identities/:id", to: "identities.show"
      patch "/identities/:id", to: "identities.update"

      get "/payers", to: "payers.index"
      post "/payers", to: "payers.create"
      get "/payers/:id", to: "payers.show"
      patch "/payers/:id", to: "payers.update"

      post "/invoices", to: "invoices.create"
      get "/invoices/:id", to: "invoices.show"
      get "/invoices/:id/pdf", to: "invoices.pdf"

      get "/dps_schema", to: "dps_schema.show"
      get "/fiscal_statements", to: "fiscal_statements.index"
      post "/fiscal_statements", to: "fiscal_statements.create"
      get "/fiscal_statements/:id", to: "fiscal_statements.show"
      delete "/fiscal_statements/:id", to: "fiscal_statements.destroy"
      post "/fiscal_statements/:id/outcome", to: "fiscal_statements.outcome"
      get "/fiscal_statements/:id/danfse", to: "fiscal_statements.danfse"
      put "/fiscal_statements/:id/danfse", to: "fiscal_statements.attach_danfse"
      get "/fiscal_statements/:id/nfse", to: "fiscal_statements.nfse"

      get "/municipal_service_codes", to: "municipal_service_codes.index"
      post "/nfse_imports", to: "nfse_imports.create"
      post "/municipal_code_lists", to: "municipal_code_lists.update"

      get "/payments", to: "payments.index"
      get "/payments/:id", to: "payments.show"
      post "/payments/:id/combine", to: "payments.combine"

      # Anything else under /api is a JSON 404.
      %i[get post put patch delete].each { public_send(_1, "/*path", to: "not_found") }
    end
  end
end
