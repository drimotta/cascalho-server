# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  # A DPS's content fitted to an environment's layout (libnfse's schema tree
  # of infDPS). The layouts of production and produção restrita differ in
  # where they keep some elements: production's v1.01 of 2026-02-09 has
  # finNFSe, indDest and dest inside IBSCBS and CST and cClassTrib inside
  # gIBSCBS; produção restrita keeps the first ones at the top and the
  # others right under trib. An element where the layout has it stays; one
  # the layout keeps elsewhere moves there whole: to the element of its
  # name that shares the most of its path (CST under IBSCBS, not PIS's);
  # one it has nowhere, or in two places alike, is dropped.
  module DpsLayout
    module_function

    def fit(content, infdps)
      index = elements(infdps, [])
      out = {}
      place(content, [], infdps, index, out)
      out
    end

    def place(values, path, elem, index, out)
      values.each do |name, value|
        child = children(elem).find { _1["name"] == name }
        if child
          put(child, path + [name], value, index, out)
        else
          target = nearest(index.select { |p, _| p.last == name }, path + [name])
          put(target[1], target[0], value, index, out) if target
        end
      end
    end

    def put(elem, path, value, index, out)
      if value.is_a?(Hash) && elem["items"].any?
        place(value, path, elem, index, out)
      else
        *parents, last = path
        parents.reduce(out) { |h, k| h[k] ||= {} }[last] = value
      end
    end

    # The candidate whose path shares the longest start with `path`, if one
    # alone does.
    def nearest(candidates, path)
      shared = ->((p, _)) { p.zip(path).take_while { |a, b| a == b }.size }
      best = candidates.map(&shared).max
      winners = candidates.select { shared.(_1) == best }
      winners.first if winners.size == 1
    end

    # [[path, element]] for every element under elem.
    def elements(elem, path)
      children(elem).flat_map { |c| [[path + [c["name"]], c], *elements(c, path + [c["name"]])] }
    end

    def children(elem) = elem["items"].flat_map { _1["choice"] || [_1] }
  end
end
