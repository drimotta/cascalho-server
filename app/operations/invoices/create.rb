# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "date"

module Cascalho
  module Operations
    module Invoices
      # Numbers, renders and stores an invoice, and starts its payment.
      class Create < Cascalho::Operation
        include Deps["repos.invoice_repo", "repos.identity_repo", "repos.payer_repo", "repos.payment_repo",
          "invoice_renderer"]

        CURRENCIES = %w[BRL USD EUR].freeze

        def call(user_id:, params:, today: Brasilia.today)
          p = params.to_h.transform_keys(&:to_sym)
          identity, payer, items = step validate(user_id, p)
          invoice_repo.transaction do
            number = invoice_repo.next_number(identity[:id])
            attributes = {
              identity_id: identity[:id], payer_id: payer[:id], number:, issued_on: today,
              due_on: Date.iso8601(p[:due_on]), currency: p[:currency], language: payer[:language],
              items:, notes: p[:notes].to_s.strip, total_cents: items.sum { line_total(_1) }
            }
            pdf = step render(identity, payer, attributes)
            invoice = invoice_repo.create(user_id, attributes.merge(pdf: Sequel.blob(pdf)))
            payment_repo.create(user_id, identity_id: identity[:id], payer_id: payer[:id], invoice_id: invoice[:id])
            invoice
          end
        end

        private

        def line_total(item) = item["unit_price_cents"] * item["quantity"] - item["discount_cents"]

        def validate(user_id, p)
          errors = FieldErrors.new
          identity = identity_repo.find(user_id, p[:identity_id])
          payer = payer_repo.find(user_id, p[:payer_id])
          errors.add(:identity_id, :not_found) unless identity
          errors.add(:payer_id, :not_found) unless payer
          errors.add(:due_on, :invalid_date) unless date?(p[:due_on])
          errors.add(:currency, :invalid_option) unless CURRENCIES.include?(p[:currency])
          items = Array(p[:items]).each_with_index.map { |item, i| item(item.to_h.transform_keys(&:to_s), i, errors) }
          errors.add(:items, :required) if items.empty?
          errors.empty? ? Success([identity, payer, items]) : Failure([:invalid, errors.to_h])
        end

        def item(item, index, errors)
          field = "items[#{index}]"
          description = item["description"].to_s.strip
          price, quantity, discount = %w[unit_price_cents quantity discount_cents].map { integer(item[_1]) }
          discount ||= 0 if item["discount_cents"].nil?
          errors.add("#{field}.description", :required) if description.empty?
          errors.add("#{field}.unit_price_cents", :not_negative) unless price&.>=(0)
          errors.add("#{field}.quantity", :positive) unless quantity&.positive?
          if price && quantity && !(discount && discount.between?(0, [price * quantity, 0].max))
            errors.add("#{field}.discount_cents", :invalid_discount)
          end
          {"description" => description, "unit_price_cents" => price, "quantity" => quantity, "discount_cents" => discount}
        end

        def integer(value) = value.is_a?(Integer) ? value : Integer(value.to_s, 10, exception: false)

        def date?(value)
          !!Date.iso8601(value.to_s)
        rescue Date::Error
          false
        end

        def render(identity, payer, invoice)
          Success(invoice_renderer.call(InvoiceParams.build(identity:, payer:, invoice:)))
        rescue InvoiceRenderer::Invalid => e
          fields = e.fields.to_h { |field, messages| [field, messages.map { {code: "invoice", detail: _1} }] }
          Failure([:invalid, fields])
        end
      end
    end
  end
end
