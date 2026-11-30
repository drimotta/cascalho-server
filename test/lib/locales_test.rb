# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"
require "yaml"

# Every message exists in every language.
class LocalesTest < Hanami::Minitest::Test
  def keys(hash, prefix = nil)
    hash.flat_map { |k, v| v.is_a?(Hash) ? keys(v, [prefix, k].compact.join(".")) : [[prefix, k].compact.join(".")] }
  end

  test "pt-BR, en-US and es-LA have the same messages" do
    catalogues = Cascalho::App::LOCALES.to_h do |locale|
      [locale, keys(YAML.load_file(Hanami.app.root.join("config/i18n/#{locale}.yml"))[locale.to_s]).sort]
    end
    reference = catalogues.delete(:"pt-BR")
    catalogues.each { |locale, ks| assert_equal reference, ks, "#{locale} differs from pt-BR" }
  end
end
