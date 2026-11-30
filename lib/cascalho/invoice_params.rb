# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  # What invoice-cli receives for an invoice.
  module InvoiceParams
    module_function

    def build(identity:, payer:, invoice:)
      {
        number: invoice[:number].to_s,
        issued_on: invoice[:issued_on].to_s,
        due_on: invoice[:due_on].to_s,
        currency: invoice[:currency],
        language: invoice[:language],
        issuer: {
          name: identity[:name],
          document: format_document(identity[:document]),
          address: identity[:address],
          logo_svg: identity[:logo_svg],
          banking: identity[:banking]
        }.compact,
        payer: {
          name: payer[:name],
          document: payer[:document_kind] == "none" ? nil : format_document(payer[:document]),
          address: Taker.address_lines(payer)
        }.compact,
        items: invoice[:items],
        notes: invoice[:notes]
      }
    end

    def format_document(digits)
      case digits.to_s
      when /\A(\d{2})(\d{3})(\d{3})(\d{4})(\d{2})\z/ then "#{$1}.#{$2}.#{$3}/#{$4}-#{$5}"
      when /\A(\d{3})(\d{3})(\d{3})(\d{2})\z/ then "#{$1}.#{$2}.#{$3}-#{$4}"
      else digits
      end
    end
  end
end
