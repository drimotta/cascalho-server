# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Operations
    module Identities
      # Creates an identity, or updates one with the fields given.
      class Save < Cascalho::Operation
        include Deps["repos.identity_repo"]

        FIELDS = %i[name address document municipal_registration municipality_code
          simples_nacional simples_settlement special_regime logo_svg banking].freeze
        BANKING = %w[holder location bank bank_address swift iban routing branch account].freeze
        # opSimpNac: 1 not opting, 2 MEI, 3 ME/EPP. regEspTrib: 0 none to 6.
        SIMPLES_NACIONAL = %w[1 2 3].freeze
        # regApTribSN, for a ME/EPP (opSimpNac 3): 1 all through the Simples,
        # 2 the federal taxes through it and the ISSQN not, 3 neither.
        SIMPLES_SETTLEMENTS = %w[1 2 3].freeze
        SPECIAL_REGIMES = %w[0 1 2 3 4 5 6 9].freeze

        def call(user_id:, params:, id: nil)
          current = id && step(existing(user_id, id))
          attributes = step validate(normalize(params), current)
          id ? identity_repo.update(user_id, id, attributes) : identity_repo.create(user_id, attributes)
        end

        private

        def existing(user_id, id)
          identity = identity_repo.find(user_id, id)
          identity ? Success(identity) : Failure(:not_found)
        end

        def normalize(params)
          given = params.to_h.transform_keys(&:to_sym).slice(*FIELDS)
          given[:document] = Documents.digits(given[:document]) if given.key?(:document)
          given[:address] = Array(given[:address]).map(&:to_s).map(&:strip).reject(&:empty?) if given.key?(:address)
          if given.key?(:banking)
            banking = given[:banking].to_h.transform_keys(&:to_s)
            given[:banking] = BANKING.to_h { [_1, banking[_1].to_s.strip] }.reject { |_, v| v.empty? }
          end
          %i[name municipal_registration municipality_code simples_nacional simples_settlement special_regime].each do |f|
            given[f] = given[f].to_s.strip if given.key?(f)
          end
          given
        end

        def validate(given, current)
          errors = FieldErrors.new
          if given.key?(:logo_svg)
            logo = given[:logo_svg].to_s
            given[:logo_svg] = logo.empty? ? nil : sanitize(logo, errors)
          end
          merged = (current || {address: [], banking: {}, special_regime: "0"}).merge(given)
          errors.required(:name, merged[:name])
          if !Documents.cnpj?(merged[:document])
            errors.add(:document, merged[:document].to_s.empty? ? :required : :invalid_cnpj)
          end
          errors.required(:municipal_registration, merged[:municipal_registration])
          errors.add(:municipality_code, :invalid_municipality) unless merged[:municipality_code].to_s.match?(/\A\d{7}\z/)
          errors.add(:simples_nacional, :invalid_option) unless SIMPLES_NACIONAL.include?(merged[:simples_nacional])
          errors.add(:special_regime, :invalid_option) unless SPECIAL_REGIMES.include?(merged[:special_regime])
          # Anexo I E0166: a ME/EPP must say how it settles; no one else may.
          if merged[:simples_nacional] == "3"
            errors.add(:simples_settlement, :invalid_option) unless SIMPLES_SETTLEMENTS.include?(merged[:simples_settlement])
          else
            merged[:simples_settlement] = nil
          end
          return Failure([:invalid, errors.to_h]) unless errors.empty?

          given[:document_kind] = "cnpj" if given.key?(:document)
          return Success(merged.merge(document_kind: "cnpj")) unless current

          # The settlement goes with the regime that has it.
          given[:simples_settlement] = merged[:simples_settlement] if given.key?(:simples_nacional) || given.key?(:simples_settlement)
          Success(given)
        end

        def sanitize(logo, errors)
          SvgSanitizer.call(logo)
        rescue SvgSanitizer::Invalid
          errors.add(:logo_svg, :invalid_svg)
          nil
        end
      end
    end
  end
end
