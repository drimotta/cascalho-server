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

      get "/payments", to: "payments.index"
    end
  end
end
