# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "test_helper"
require "open3"
require "tmpdir"
require "fileutils"

# bin/deploy builds a release tarball; bin/install-release, run on the
# server, installs it next to the earlier ones and switches to it. Both run
# here against a temporary directory, with the libraries already built.
class DeployTest < Hanami::Minitest::Test
  ROOT = Hanami.app.root.to_s

  def setup
    super
    @tmp = Dir.mktmpdir
    @invoice = File.join(@tmp, "invoice")
    File.write(@invoice, "#!/bin/sh\n[ \"$1\" = -languages ] && echo en-US\n")
    File.chmod(0o755, @invoice)
    @web = File.join(@tmp, "web")
    FileUtils.mkdir_p(@web)
    File.write(File.join(@web, "index.html"), "<!doctype html>")
  end

  def teardown
    FileUtils.rm_rf(@tmp)
    super
  end

  def build_env
    {"LIBNFSE_SO" => Hanami.app["settings"].libnfse, "INVOICE_BIN" => @invoice, "WEB_DIST" => @web,
     "DIST" => File.join(@tmp, "dist")}
  end

  def build
    out, err, status = Bundler.with_unbundled_env { Open3.capture3(build_env, "bin/deploy", "--build", chdir: ROOT) }
    assert status.success?, err
    tarball = out.lines.last.strip
    assert File.exist?(tarball), out
    tarball
  end

  def contents(tarball)
    out, _, status = Open3.capture3("tar", "tzf", tarball)
    assert status.success?
    out.lines.map(&:strip)
  end

  test "the tarball holds the committed app, the libraries and the web app, and no tests" do
    files = contents(build)
    %w[config.ru Gemfile.lock config/app.rb vendor/libnfse.so vendor/invoice public/index.html REVISION].each do
      assert_includes files, _1
    end
    refute files.any? { _1.start_with?("test/") }, "no tests"
    refute_includes files, ".env.test"
    refute_includes files, ".env"
  end

  test "the build stops when the web app is not built" do
    env = build_env.merge("WEB_DIST" => File.join(@tmp, "no-web"))
    _, err, status = Bundler.with_unbundled_env { Open3.capture3(env, "bin/deploy", "--build", chdir: ROOT) }
    refute status.success?
    assert_match(%r{make -C ../cascalho-web install build}, err)
  end

  def deploy_dir
    @deploy_dir ||= File.join(@tmp, "srv").tap do |dir|
      FileUtils.mkdir_p(File.join(dir, "shared/db"))
      File.write(File.join(dir, "shared/.env"), <<~ENV)
        HANAMI_ENV=production
        DATABASE_URL=sqlite://#{dir}/shared/db/cascalho.sqlite
        SESSION_SECRET=#{"s" * 64}
      ENV
    end
  end

  def install(*args, env: {})
    env = {"DEPLOY_DIR" => deploy_dir, "RESTART" => "touch #{deploy_dir}/restarted",
           "HANAMI_ENV" => nil, "DATABASE_URL" => nil, "SESSION_SECRET" => nil, "INVOICE_CLI" => nil}.merge(env)
    Bundler.with_unbundled_env { Open3.capture3(env, File.join(ROOT, "bin/install-release"), *args, chdir: @tmp) }
  end

  test "says so when shared/.env is missing, and leaves no release behind" do
    tarball = build
    File.delete(File.join(deploy_dir, "shared/.env"))
    _, err, status = install(tarball)
    refute status.success?
    assert_match(%r{shared/\.env}, err)
    assert_empty Dir[File.join(deploy_dir, "releases/*")]
  end

  # Over a non-interactive ssh the PATH is bare: install-release finds
  # Ruby in ~/.rubies/current, where the server's Ruby is installed.
  test "finds Ruby in ~/.rubies/current when the PATH has none" do
    home = File.join(@tmp, "home")
    FileUtils.mkdir_p(File.join(home, ".rubies"))
    File.symlink(File.dirname(File.dirname(RbConfig.ruby)), File.join(home, ".rubies/current"))
    _, err, status = install(build, env: {"HOME" => home, "PATH" => "/usr/bin:/bin"})
    assert status.success?, err
  end

  def current = File.realpath(File.join(deploy_dir, "current"))

  test "installs a release, migrates and switches to it, then rolls back" do
    tarball = build
    _, err, status = install(tarball)
    assert status.success?, err
    first = current
    assert File.exist?(File.join(first, "vendor/libnfse.so"))
    assert File.exist?(File.join(deploy_dir, "restarted"))
    tables, = Open3.capture2("sqlite3", File.join(deploy_dir, "shared/db/cascalho.sqlite"), ".tables")
    assert_includes tables, "fiscal_statements"

    sleep 1.1 # releases are named by the second
    _, err, status = install(tarball)
    assert status.success?, err
    refute_equal first, current
    backups = Dir[File.join(deploy_dir, "shared/backups/*.sqlite")]
    assert_equal 1, backups.size, "the database is backed up before migrating"

    _, err, status = install("--rollback")
    assert status.success?, err
    assert_equal first, current
  end

  test "a release that cannot load libnfse is not switched to" do
    tarball = build
    _, _, status = install(tarball)
    assert status.success?
    before = current
    broken = File.join(@tmp, "broken.so")
    File.write(broken, "not a library")
    out, = Bundler.with_unbundled_env { Open3.capture3(build_env.merge("LIBNFSE_SO" => broken), "bin/deploy", "--build", chdir: ROOT) }
    sleep 1.1
    _, err, status = install(out.lines.last.strip)
    refute status.success?
    assert_match(/libnfse/, err)
    assert_equal before, current
  end
end
