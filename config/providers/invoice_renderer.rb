# frozen_string_literal: true

Hanami.app.register_provider :invoice_renderer do
  start do
    register "invoice_renderer", Cascalho::InvoiceRenderer.new(binary: target["settings"].invoice_cli)
  end
end
