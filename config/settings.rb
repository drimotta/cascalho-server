# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  class Settings < Hanami::Settings
    # Signs the session cookie: 64 characters or more.
    setting :session_secret, constructor: Types::String.constrained(min_size: 64)
    # Which RFB environment this deployment talks to.
    setting :nfse_environment, default: "staging", constructor: Types::String.enum("staging", "production")
    # A release carries its own invoice-cli and libnfse in vendor/ (see
    # bin/deploy); in development they come from the sibling checkouts.
    VENDOR = File.expand_path("../vendor", __dir__)

    # The invoice-cli binary.
    setting :invoice_cli, constructor: Types::String,
      default: File.exist?("#{VENDOR}/invoice") ? "#{VENDOR}/invoice" : "invoice"
    # libnfse built without the token (make server-lib in libnfse).
    setting :libnfse, constructor: Types::String,
      default: ["#{VENDOR}/libnfse.so",
        File.expand_path("../../libnfse/target/server/release/libnfse.#{RbConfig::CONFIG["SOEXT"]}", __dir__)]
        .find { File.exist?(_1) } || "#{VENDOR}/libnfse.so"
  end
end
