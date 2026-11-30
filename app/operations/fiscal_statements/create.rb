# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "date"

module Cascalho
  module Operations
    module FiscalStatements
      # Builds and numbers a DPS for the agent to sign, and puts it in a
      # payment: its invoice's, or a new one.
      class Create < Cascalho::Operation
        include Deps["nfse", "settings", "repos.fiscal_statement_repo", "repos.identity_repo",
          "repos.payer_repo", "repos.invoice_repo", "repos.payment_repo"]

        AMOUNT = /\A\d{1,13}(\.\d{1,2})?\z/
        # A clash moves the number on by a second, at most this many times.
        MAX_TRIES = 60

        def call(user_id:, params:, now: Brasilia.now)
          p = params.to_h.transform_keys(&:to_sym)
          found = step validate(user_id, p)
          step settled(found[:identity])
          content = DpsContent.build(fields: p[:content].to_h.transform_keys(&:to_s), identity: found[:identity],
            payer: found[:payer], competence: p[:competence], amount: amount(p[:amount]),
            infdps: found[:reused] && nfse.dps_schema(environment)["infDPS"])
          reuse_xml = found[:reused] && (found[:reused][:nfse_xml] || found[:reused][:unsigned_xml])
          step create(user_id, found, content, reuse_xml, now)
        end

        private

        def environment = settings.nfse_environment

        def validate(user_id, p)
          errors = FieldErrors.new
          found = {identity: identity_repo.find(user_id, p[:identity_id]), payer: payer_repo.find(user_id, p[:payer_id])}
          errors.add(:identity_id, :not_found) unless found[:identity]
          errors.add(:payer_id, :not_found) unless found[:payer]
          errors.add(:competence, p[:competence].to_s.empty? ? :required : :invalid_date) unless date?(p[:competence])
          if p[:amount].to_s.strip.empty?
            errors.add(:amount, :required)
          elsif !p[:amount].to_s.strip.match?(AMOUNT) || p[:amount].to_s.to_r <= 0
            errors.add(:amount, :invalid_amount)
          end
          errors.add(:content, :invalid_option) unless p[:content].nil? || p[:content].is_a?(Hash)
          if p[:reuse_id]
            found[:reused] = fiscal_statement_repo.with_documents(user_id, p[:reuse_id])
            errors.add(:reuse_id, :not_found) unless found[:reused]
          end
          found[:payment] = payment(user_id, p[:invoice_id], found, errors) if p[:invoice_id]
          errors.empty? ? Success(found) : Failure([:invalid, errors.to_h])
        end

        # The invoice's payment, which must be free and of the same parties.
        def payment(user_id, invoice_id, found, errors)
          invoice = invoice_repo.find(user_id, invoice_id)
          unless invoice
            errors.add(:invoice_id, :not_found)
            return
          end
          if found[:identity] && found[:payer] &&
              [invoice[:identity_id], invoice[:payer_id]] != [found[:identity][:id], found[:payer][:id]]
            errors.add(:invoice_id, :other_payment)
            return
          end
          payment = payment_repo.for_invoice(user_id, invoice[:id])
          errors.add(:invoice_id, :taken) if payment[:fiscal_statement_id]
          payment
        end

        # A DPS whose outcome is unknown may have been issued: settle it first.
        def settled(identity)
          pending = fiscal_statement_repo.pending(identity[:id])
          pending ? Failure([:outcome_pending, {dps_id: pending[:dps_id], id: pending[:id]}]) : Success(nil)
        end

        def amount(value)
          int, frac = value.to_s.strip.split(".")
          "#{int.to_i}.#{frac.to_s.ljust(2, "0")}"
        end

        def create(user_id, found, content, reuse_xml, now)
          MAX_TRIES.times do |second|
            at = now + second
            serie, n_dps = at.year.to_s, at.strftime("%m%d%H%M%S")
            begin
              dps = nfse.build_dps(environment:, serie:, n_dps:, emitted_at: now.iso8601, content:, reuse_xml:)
            rescue Nfse::Invalid => e
              return Failure([:invalid, {"content" => [{code: "dps", detail: e.message}]}])
            end
            summary = nfse.dps_summary(dps["xml"])
            statement = insert(user_id, found, {
              identity_id: found[:identity][:id], payer_id: found[:payer][:id],
              reused_from_id: found[:reused]&.dig(:id), environment:, serie:, n_dps:, dps_id: dps["id"],
              status: "built", competence: Date.iso8601(summary["competence"]), amount: summary["amount"],
              description: summary["description"], content:, unsigned_xml: dps["xml"]
            })
            return Success(statement.merge(xml: dps["xml"], summary:)) if statement
          end
          raise "no free DPS number in #{MAX_TRIES} seconds"
        end

        # The new statement, or nil when its number was taken meanwhile.
        def insert(user_id, found, attributes)
          fiscal_statement_repo.transaction do
            statement = fiscal_statement_repo.create(user_id, attributes)
            if found[:payment]
              payment_repo.update(user_id, found[:payment][:id], fiscal_statement_id: statement[:id])
            else
              payment_repo.create(user_id, identity_id: attributes[:identity_id], payer_id: attributes[:payer_id],
                fiscal_statement_id: statement[:id])
            end
            statement
          end
        rescue Sequel::UniqueConstraintViolation, ROM::SQL::UniqueConstraintError => e
          raise unless e.message.include?("fiscal_statements.")

          nil
        end

        def date?(value)
          !!Date.iso8601(value.to_s)
        rescue Date::Error
          false
        end
      end
    end
  end
end
