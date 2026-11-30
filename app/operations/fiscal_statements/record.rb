# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "rexml/document"

module Cascalho
  module Operations
    module FiscalStatements
      # Records what the agent reported for a statement's DPS. The agent never
      # calls the server: the web app carries its result here.
      class Record < Cascalho::Operation
        include Deps["repos.fiscal_statement_repo", "repos.payment_repo"]

        STATUSES = %w[sent authorized rejected unknown].freeze

        def call(user_id:, id:, params:)
          p = params.to_h.transform_keys(&:to_sym)
          statement = step find(user_id, id)
          step open(statement)
          attributes = step validate(statement, p)
          fiscal_statement_repo.transaction do
            payment_repo.detach_statement(statement[:id]) if attributes[:status] == "rejected"
            fiscal_statement_repo.update(user_id, statement[:id], attributes)
          end
        end

        private

        def find(user_id, id)
          statement = fiscal_statement_repo.with_documents(user_id, id)
          statement ? Success(statement) : Failure(:not_found)
        end

        def open(statement)
          return Success(nil) unless Repos::FiscalStatementRepo::SETTLED.include?(statement[:status])

          Failure([:already_settled, {status: statement[:status]}])
        end

        def validate(statement, p)
          errors = FieldErrors.new
          status = p[:status].to_s
          errors.add(:status, :invalid_option) unless STATUSES.include?(status)
          attributes = {status:}
          attributes[:signed_xml] = signed(statement, p[:signed_xml], errors) if p[:signed_xml]
          case status
          when "authorized" then attributes.merge!(authorized(statement, p, errors))
          when "rejected" then attributes[:messages] = Array(p[:messages]).map(&:to_s)
          end
          errors.empty? ? Success(attributes) : Failure([:invalid, errors.to_h])
        end

        def signed(statement, xml, errors)
          errors.add(:signed_xml, :other_dps) unless dps_ids(xml).include?(statement[:dps_id])
          xml
        end

        def authorized(statement, p, errors)
          errors.required(:chave_acesso, p[:chave_acesso])
          errors.required(:nfse_xml, p[:nfse_xml])
          return {} if p[:nfse_xml].to_s.empty?

          doc = parse(p[:nfse_xml])
          inf = doc && REXML::XPath.first(doc, "//*[local-name()='infNFSe']")
          if !inf || !dps_ids(p[:nfse_xml]).include?(statement[:dps_id])
            errors.add(:nfse_xml, :other_dps)
            return {}
          end
          errors.add(:chave_acesso, :other_key) unless p[:chave_acesso].to_s.empty? || inf.attributes["Id"] == "NFS#{p[:chave_acesso]}"
          number = REXML::XPath.first(inf, "*[local-name()='nNFSe']")&.text
          attributes = {chave_acesso: p[:chave_acesso], nfse_xml: p[:nfse_xml], nfse_number: number&.to_i}
          attributes[:danfse_pdf] = danfse(p[:danfse_pdf_b64], errors) if p[:danfse_pdf_b64]
          attributes
        end

        def danfse(b64, errors)
          pdf = b64.to_s.unpack1("m0")
          return Sequel.blob(pdf) if pdf.start_with?("%PDF-")

          errors.add(:danfse_pdf_b64, :invalid_option)
          nil
        rescue ArgumentError
          errors.add(:danfse_pdf_b64, :invalid_option)
          nil
        end

        def dps_ids(xml)
          doc = parse(xml)
          return [] unless doc

          REXML::XPath.match(doc, "//*[local-name()='infDPS']").map { _1.attributes["Id"] }
        end

        def parse(xml)
          REXML::Document.new(xml.to_s)
        rescue REXML::ParseException
          nil
        end
      end
    end
  end
end
