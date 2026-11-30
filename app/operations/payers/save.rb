# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Operations
    module Payers
      # Creates a payer, or updates one with the fields given.
      class Save < Cascalho::Operation
        include Deps["repos.payer_repo"]

        FIELDS = %i[name document_kind document no_nif_reason country municipality_code postal_code
          city state_region street number complement district phone email language].freeze
        LANGUAGES = %w[pt-BR en-US es-LA].freeze

        def call(user_id:, params:, id: nil)
          current = id && step(existing(user_id, id))
          given = normalize(params)
          merged = step validate((current || {}).merge(given))
          id ? payer_repo.update(user_id, id, given.merge(merged.slice(:document, :postal_code))) : payer_repo.create(user_id, merged)
        end

        private

        def existing(user_id, id)
          payer = payer_repo.find(user_id, id)
          payer ? Success(payer) : Failure(:not_found)
        end

        def normalize(params)
          given = params.to_h.transform_keys(&:to_sym).slice(*FIELDS)
          given.transform_values { _1.nil? ? nil : _1.to_s.strip }.tap do |g|
            g[:country] = g[:country].upcase if g[:country]
          end
        end

        def validate(p)
          errors = FieldErrors.new
          %i[name street number district].each { errors.required(_1, p[_1]) }
          errors.add(:language, :invalid_option) unless LANGUAGES.include?(p[:language])
          errors.add(:country, :invalid_country) unless p[:country].to_s.match?(/\A[A-Z]{2}\z/)
          p[:country] == "BR" ? brazilian(p, errors) : foreign(p, errors)
          return Failure([:invalid, errors.to_h]) unless errors.empty?

          Success(p)
        end

        def brazilian(p, errors)
          p[:document] = Documents.digits(p[:document])
          p[:postal_code] = Documents.digits(p[:postal_code])
          case p[:document_kind]
          when "cnpj" then errors.add(:document, :invalid_cnpj) unless Documents.cnpj?(p[:document])
          when "cpf" then errors.add(:document, :invalid_cpf) unless Documents.cpf?(p[:document])
          else errors.add(:document_kind, :invalid_option)
          end
          errors.add(:municipality_code, :invalid_municipality) unless p[:municipality_code].to_s.match?(/\A\d{7}\z/)
          errors.add(:postal_code, :invalid_cep) unless p[:postal_code].match?(/\A\d{8}\z/)
        end

        def foreign(p, errors)
          case p[:document_kind]
          when "nif" then errors.required(:document, p[:document])
          when "none" then errors.add(:no_nif_reason, :invalid_option) unless %w[0 1 2].include?(p[:no_nif_reason])
          else errors.add(:document_kind, :invalid_option)
          end
          errors.required(:city, p[:city])
          errors.required(:postal_code, p[:postal_code])
        end
      end
    end
  end
end
