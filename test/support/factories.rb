# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Factories
  LOGO = "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='40'><rect width='100' height='40' fill='#1a237e'/></svg>"

  def identity_attributes(**overrides)
    {
      name: "Drimotta Software Ltda",
      address: ["Rua das Acácias, 10", "Belo Horizonte, MG"],
      document: "12.345.678/0001-95",
      municipal_registration: "9876543001",
      municipality_code: "3106200",
      simples_nacional: "1",
      special_regime: "0",
      logo_svg: LOGO,
      banking: {
        holder: "Drimotta Software Ltda", location: "Belo Horizonte, Brazil",
        bank: "Banco Exemplo", bank_address: "Av. Paulista, 1000", swift: "EXMPBRSP",
        iban: "BR1500000000000010932840814P2", routing: "", branch: "0001", account: "12345-6"
      }
    }.merge(overrides)
  end
end

class Hanami::Minitest::Test
  include Factories
end

module Factories
  def foreign_payer_attributes(**overrides)
    {
      name: "Example Corp", document_kind: "none", no_nif_reason: "2",
      country: "US", postal_code: "78701", city: "Austin", state_region: "Texas",
      street: "Main St", number: "100", complement: "Suite 200", district: "Downtown",
      email: "ap@example.com", language: "en-US"
    }.merge(overrides)
  end

  def brazilian_payer_attributes(**overrides)
    {
      name: "Cliente Nacional Ltda", document_kind: "cnpj", document: "11.222.333/0001-81",
      country: "BR", municipality_code: "3550308", postal_code: "01310-100",
      street: "Av. Paulista", number: "1000", district: "Bela Vista", language: "pt-BR"
    }.merge(overrides)
  end
end
