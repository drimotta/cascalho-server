# frozen_string_literal: true

module Cascalho
  module Repos
    class PaymentRepo < Cascalho::DB::Repo
      include Owned

      def for_invoice(user_id, invoice_id) = payments.where(user_id:, invoice_id:).one&.to_h

      private

      def table = payments
    end
  end
end
