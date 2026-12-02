# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Operations
    module NfseImports
      # Reads an earlier NFS-e for a new one: the DPS fields that carry over
      # (moved to where this environment's layout keeps them: an NFS-e from
      # production read in produção restrita, say),
      # its amount and competence, and the identity (prest) and payer (toma)
      # it names, taken from the user's or created when there are none.
      # Records already there are never changed.
      class Create < Cascalho::Operation
        include Deps["nfse", "settings", "repos.identity_repo", "repos.payer_repo", "repos.fiscal_statement_repo",
          save_identity: "operations.identities.save", save_payer: "operations.payers.save"]

        MAX_BYTES = 1_048_576
        # What each DPS has anew, and what the server fills in from the
        # identity, the payer, the amount and the date.
        DROPPED = %w[tpAmb dhEmi verAplic serie nDPS dCompet cLocEmi prest toma].freeze

        def call(user_id:, xml:)
          read = step parse(xml)
          dps = read[:infdps]
          # Both or neither: a payer that cannot be created undoes the identity.
          result = nil
          fiscal_statement_repo.transaction do |t|
            identity = identity(user_id, dps["prest"], read)
            result = identity.success? ? payer(user_id, dps["toma"]).fmap { {identity: identity.value!, payer: _1} } : identity
            t.rollback! if result.failure?
          end
          made = step(result)
          made.merge(content: DpsLayout.fit(content(dps), nfse.dps_schema(settings.nfse_environment)["infDPS"]), amount: dps.dig("valores", "vServPrest", "vServ"),
            competence: dps["dCompet"], nfse_number: read[:nfse_number])
        end

        private

        def parse(xml)
          return invalid(:too_large) if xml.to_s.bytesize > MAX_BYTES

          Success(NfseXml.read(xml))
        rescue NfseXml::Invalid
          invalid(:not_nfse)
        end

        def invalid(code)
          errors = FieldErrors.new
          errors.add(:xml, code)
          Failure([:invalid, errors.to_h])
        end

        def content(dps)
          content = dps.except(*DROPPED)
          valores = content["valores"].is_a?(Hash) ? content["valores"].except("vServPrest") : nil
          valores.nil? || valores.empty? ? content.delete("valores") : content["valores"] = valores
          content
        end

        def found(record, created) = Success({id: record[:id], name: record[:name], created:})

        def identity(user_id, prest, read)
          prest = prest.is_a?(Hash) ? prest : {}
          document = prest["CNPJ"] || prest["CPF"]
          existing = identity_repo.all(user_id).find { Documents.digits(_1[:document]) == document }
          return found(existing, false) if existing

          emit = read[:emit] || {}
          address = emit["enderNac"] || {}
          params = {name: emit["xNome"], document:, municipal_registration: prest["IM"] || emit["IM"],
                    municipality_code: address["cMun"], address: address_lines(address, read[:place]),
                    simples_nacional: prest.dig("regTrib", "opSimpNac"),
                    simples_settlement: prest.dig("regTrib", "regApTribSN"), special_regime: prest.dig("regTrib", "regEspTrib") || "0"}
          save_identity.(user_id:, params:).fmap { {id: _1[:id], name: _1[:name], created: true} }
        end

        def address_lines(address, place)
          cep = address["CEP"].to_s.sub(/\A(\d{5})(\d{3})\z/, '\1-\2')
          [[address["xLgr"], address["nro"], address["xCpl"]].compact.join(", "), address["xBairro"],
            [place, address["UF"]].compact.join(", "), cep].reject { _1.to_s.empty? }
        end

        def payer(user_id, toma)
          params = payer_params(toma.is_a?(Hash) ? toma : {})
          existing = payer_repo.all(user_id).find { same_payer?(_1, params) }
          return found(existing, false) if existing

          save_payer.(user_id:, params:).fmap { {id: _1[:id], name: _1[:name], created: true} }
        end

        # The inverse of Taker.toma.
        def payer_params(toma)
          place = toma["end"].is_a?(Hash) ? toma["end"] : {}
          national = place["endNac"].is_a?(Hash) ? place["endNac"] : nil
          foreign = place["endExt"].is_a?(Hash) ? place["endExt"] : {}
          kind, document = %w[CNPJ CPF NIF].filter_map { |k| toma[k] && [k.downcase, toma[k]] }.first || ["none", nil]
          country = national ? "BR" : foreign["cPais"].to_s.upcase
          {name: toma["xNome"], document_kind: kind, document:, no_nif_reason: kind == "none" ? toma["cNaoNIF"] : nil,
           country:, municipality_code: national&.dig("cMun"), postal_code: national ? national["CEP"] : foreign["cEndPost"],
           city: foreign["xCidade"], state_region: foreign["xEstProvReg"], street: place["xLgr"], number: place["nro"],
           complement: place["xCpl"], district: place["xBairro"], phone: toma["fone"], email: toma["email"],
           language: country == "BR" ? "pt-BR" : "en-US"}.compact
        end

        # The same document; without one, the same name and country.
        def same_payer?(payer, params)
          if params[:document]
            Documents.digits(payer[:document]) == Documents.digits(params[:document]) && !Documents.digits(params[:document]).empty? ||
              payer[:document].to_s.strip.casecmp?(params[:document].to_s.strip) && payer[:document_kind] == params[:document_kind]
          else
            payer[:name].to_s.strip.casecmp?(params[:name].to_s.strip) && payer[:country] == params[:country]
          end
        end
      end
    end
  end
end
