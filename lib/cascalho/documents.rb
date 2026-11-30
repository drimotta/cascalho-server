# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  # Brazilian tax ids: CNPJ (14 digits) and CPF (11), with check digits.
  module Documents
    module_function

    def digits(text) = text.to_s.gsub(/\D/, "")

    def cnpj?(text)
      d = digits(text)
      return false unless d.size == 14 && d !~ /\A(\d)\1+\z/

      check = lambda do |base, weights|
        sum = base.chars.zip(weights).sum { |c, w| c.to_i * w }
        r = sum % 11
        r < 2 ? 0 : 11 - r
      end
      first = check.(d[0, 12], [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2])
      second = check.(d[0, 12] + first.to_s, [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2])
      d[12, 2] == "#{first}#{second}"
    end

    def cpf?(text)
      d = digits(text)
      return false unless d.size == 11 && d !~ /\A(\d)\1+\z/

      check = lambda do |base|
        sum = base.chars.each_with_index.sum { |c, i| c.to_i * (base.size + 1 - i) }
        r = (sum * 10) % 11
        r == 10 ? 0 : r
      end
      first = check.(d[0, 9])
      second = check.(d[0, 9] + first.to_s)
      d[9, 2] == "#{first}#{second}"
    end
  end
end
