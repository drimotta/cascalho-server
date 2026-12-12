# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Operations
    module FiscalStatements
      # Stores the DANFSe of an authorized statement when the agent could not
      # fetch it with the NFS-e: the page asks the agent again later and
      # carries the PDF here.
      class AttachDanfse < Cascalho::Operation
        include Deps["repos.fiscal_statement_repo"]

        # @param user_id [Integer] the statement's owner
        # @param id [Integer, String] the statement
        # @param danfse_pdf_b64 [String, nil] the PDF in base64, as the agent
        #   sends it
        # @return [Dry::Monads::Result] Success(statement), or
        #   Failure(:not_found), Failure(:not_authorized) or
        #   Failure(:invalid, fields)
        def call(user_id:, id:, danfse_pdf_b64:)
          statement = step find(user_id, id)
          pdf = step decode(danfse_pdf_b64)
          # A DANFSe already stored is replaced: ADN serves the same document
          # for the same chave de acesso.
          fiscal_statement_repo.update(user_id, statement[:id], danfse_pdf: pdf)
        end

        private

        def find(user_id, id)
          statement = fiscal_statement_repo.find(user_id, id)
          return Failure(:not_found) unless statement
          return Failure(:not_authorized) unless statement[:status] == "authorized"

          Success(statement)
        end

        def decode(b64)
          errors = FieldErrors.new
          errors.required(:danfse_pdf_b64, b64)
          pdf = DanfsePdf.decode(b64, errors) if errors.empty?
          errors.empty? ? Success(pdf) : Failure([:invalid, errors.to_h])
        end
      end
    end
  end
end
