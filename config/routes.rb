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
    end
  end
end
