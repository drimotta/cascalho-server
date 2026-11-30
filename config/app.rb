# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "hanami"

module Cascalho
  class App < Hanami::App
    LOCALES = %i[pt-BR en-US es-LA].freeze

    config.i18n.default_locale = :"pt-BR"
    config.i18n.available_locales = LOCALES

    config.middleware.use :body_parser, :json

    # The web app sends JSON with a SameSite=Strict cookie, so another site
    # can neither send the cookie nor a JSON body without a CORS preflight,
    # which this API never allows. That is the CSRF protection.
    config.actions.csrf_protection = false
    config.actions.sessions = :cookie, {
      key: "cascalho.session",
      secret: settings.session_secret,
      same_site: "Strict",
      httponly: true,
      secure: Hanami.env?(:production),
      expire_after: 60 * 60 * 12
    }
  end
end
