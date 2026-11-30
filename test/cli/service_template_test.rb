# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"

# The systemd unit template. bundle starts with `#!/usr/bin/env ruby`, so
# the unit's PATH must reach the Ruby the deploy user installed.
class ServiceTemplateTest < Hanami::Minitest::Test
  UNIT = File.read(File.join(Hanami.app.root.to_s, "config/deploy/cascalho.service"))

  def test_path_reaches_the_users_ruby
    path = UNIT[/^Environment=PATH=(.+)$/, 1]
    refute_nil path, "the unit sets no PATH"
    assert_equal "/home/cascalho-staging/.rubies/current/bin", path.split(":").first
  end

  def test_bundle_comes_from_that_ruby
    assert_match %r{^ExecStart=/home/cascalho-staging/\.rubies/current/bin/bundle }, UNIT
  end
end
