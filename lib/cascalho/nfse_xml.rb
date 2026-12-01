# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "rexml/document"

module Cascalho
  # An NFS-e (or a DPS) XML of the national layout, read: its infDPS as the
  # tree the form and libnfse use (an element with children an object,
  # repeated siblings a list, a leaf its text), its issuer (emit) and its
  # number. The signature and the XML declaration play no part.
  module NfseXml
    NAMESPACE = "http://www.sped.fazenda.gov.br/nfse"
    class Invalid < StandardError; end

    module_function

    def read(xml)
      doc = REXML::Document.new(xml.to_s)
      root = doc.root
      raise Invalid unless root && %w[NFSe DPS].include?(root.name) && root.namespace == NAMESPACE

      infdps = REXML::XPath.first(root, ".//*[local-name()='infDPS']")
      raise Invalid unless infdps&.namespace == NAMESPACE

      inf_nfse = root.name == "NFSe" ? REXML::XPath.first(root, "*[local-name()='infNFSe']") : nil
      {infdps: tree(infdps), emit: inf_nfse && child(inf_nfse, "emit")&.then { tree(_1) },
       nfse_number: inf_nfse && child(inf_nfse, "nNFSe")&.text&.strip,
       place: inf_nfse && child(inf_nfse, "xLocEmi")&.text&.strip}
    rescue REXML::ParseException, RuntimeError
      raise Invalid
    end

    def child(element, name) = element.elements.find { _1.name == name }

    def tree(element)
      kids = element.elements.to_a
      return element.texts.map(&:value).join.strip if kids.empty?

      kids.each_with_object({}) do |kid, out|
        value = tree(kid)
        out[kid.name] = out.key?(kid.name) ? Array(out[kid.name]).push(value) : value
      end
    end
  end
end
