# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  # The DPS content of a statement: the fields the form sent, with what the
  # server takes from the identity, the payer, the amount and the date laid
  # over them.
  module DpsContent
    # The paths the server fills in; the form leaves them out.
    FILLED = %w[cLocEmi dCompet prest toma valores/vServPrest/vServ].freeze

    module_function

    # When reusing an earlier DPS, infdps (libnfse's schema tree of infDPS)
    # clears what the earlier prest and toma held that the new ones lack.
    def build(fields:, identity:, payer:, competence:, amount:, infdps: nil)
      filled = {
        "cLocEmi" => identity[:municipality_code],
        "dCompet" => competence,
        "prest" => prest(identity),
        "toma" => Taker.toma(payer),
        "valores" => {"vServPrest" => {"vServ" => amount}}
      }
      content = deep_merge(fields, filled)
      %w[prest toma].each { content[_1] = whole(content[_1], child(infdps, _1)) } if infdps
      content
    end

    def prest(identity)
      {"CNPJ" => identity[:document], "IM" => identity[:municipal_registration],
       "regTrib" => {"opSimpNac" => identity[:simples_nacional], "regApTribSN" => identity[:simples_settlement],
                     "regEspTrib" => identity[:special_regime]}.compact}
    end

    def deep_merge(base, over)
      base.merge(over) { |_, a, b| a.is_a?(Hash) && b.is_a?(Hash) ? deep_merge(a, b) : b }
    end

    # The value with null for every child of elem it leaves out, so it
    # replaces a reused element whole instead of merging into it.
    def whole(value, elem)
      return value unless value.is_a?(Hash) && elem

      children(elem).to_h do |c|
        name = c["name"]
        [name, value.key?(name) ? whole(value[name], c) : nil]
      end.merge(value.reject { |k, _| children(elem).none? { _1["name"] == k } })
    end

    def children(elem)
      elem["items"].flat_map { _1["choice"] || [_1] }
    end

    def child(elem, name) = children(elem).find { _1["name"] == name }
  end
end
