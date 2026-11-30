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
