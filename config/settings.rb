# frozen_string_literal: true

module Cascalho
  class Settings < Hanami::Settings
    # Signs the session cookie: 64 characters or more.
    setting :session_secret, constructor: Types::String.constrained(min_size: 64)
    # Which RFB environment this deployment talks to.
    setting :nfse_environment, default: "staging", constructor: Types::String.enum("staging", "production")
    # The invoice-cli binary.
    setting :invoice_cli, default: "invoice", constructor: Types::String
  end
end
