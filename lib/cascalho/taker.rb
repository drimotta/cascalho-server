# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  # A payer as the DPS taker (toma) and as the address on an invoice.
  module Taker
    module_function

    def toma(payer)
      p = payer.to_h.transform_keys(&:to_sym)
      toma = {}
      case p[:document_kind]
      when "cnpj" then toma["CNPJ"] = p[:document]
      when "cpf" then toma["CPF"] = p[:document]
      when "nif" then toma["NIF"] = p[:document]
      else toma["cNaoNIF"] = p[:no_nif_reason]
      end
      toma["xNome"] = p[:name]
      location =
        if p[:country] == "BR"
          {"endNac" => {"cMun" => p[:municipality_code], "CEP" => p[:postal_code]}}
        else
          {"endExt" => compact("cPais" => p[:country], "cEndPost" => p[:postal_code],
            "xCidade" => p[:city], "xEstProvReg" => p[:state_region])}
        end
      toma["end"] = location.merge(compact("xLgr" => p[:street], "nro" => p[:number],
        "xCpl" => p[:complement], "xBairro" => p[:district]))
      toma.merge(compact("fone" => p[:phone], "email" => p[:email]))
    end

    # The address lines printed under the payer's name on an invoice.
    def address_lines(payer)
      p = payer.to_h.transform_keys(&:to_sym)
      street = [p[:street], p[:number], p[:complement]].compact.reject(&:empty?).join(", ")
      place =
        if p[:country] == "BR"
          [p[:postal_code] && "CEP #{p[:postal_code]}"].compact
        else
          ["#{[p[:city], p[:state_region]].compact.reject(&:empty?).join(", ")} #{p[:postal_code]}".strip]
        end
      [street, p[:district], *place, p[:country]].compact.reject(&:empty?)
    end

    def compact(hash) = hash.reject { |_, v| v.nil? || v.to_s.empty? }
  end
end
