# frozen_string_literal: true

Hanami.app.register_provider :nfse do
  start do
    register "nfse", Cascalho::Nfse.load(target["settings"].libnfse)
  end
end
