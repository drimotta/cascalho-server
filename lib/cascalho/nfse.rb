# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "ffi"
require "json"

module Cascalho
  # libnfse built without the token (make server-lib in ../libnfse): it builds
  # and reads DPS, and never signs. Every call is a JSON request and a JSON
  # response, the same C ABI the agent uses.
  class Nfse
    # The library refused the input; the message says why.
    class Invalid < StandardError; end

    class Failed < StandardError; end

    OK = 0
    ERR_INPUT = 1

    module C
      extend FFI::Library

      def self.load(path)
        ffi_lib path
        attach_function :nfse_version, [], :string
        %i[nfse_build_dps nfse_dps_summary nfse_dps_schema].each do |name|
          attach_function name, %i[string pointer], :int32
        end
        attach_function :nfse_free, [:pointer], :void
      end
    end

    def self.load(path)
      raise Failed, "libnfse not found at #{path}; run make server-lib in libnfse" unless File.exist?(path)

      C.load(path) unless C.respond_to?(:nfse_version)
      new
    end

    def version = C.nfse_version

    # {"id", "xml"} of an unsigned DPS.
    def build_dps(environment:, serie:, n_dps:, emitted_at:, content:, reuse_xml: nil)
      call(:nfse_build_dps, {environment:, serie:, n_dps:, emitted_at:, content:, reuse_xml:}.compact)
    end

    def dps_summary(xml) = call(:nfse_dps_summary, {xml:})

    def dps_schema(environment) = call(:nfse_dps_schema, {environment:})

    private

    def call(function, request)
      out = FFI::MemoryPointer.new(:pointer)
      code = C.public_send(function, JSON.generate(request), out)
      response = take(out.read_pointer)
      return response if code == OK

      message = response.dig("error", "message") || "libnfse error #{code}"
      raise(code == ERR_INPUT ? Invalid : Failed, message)
    end

    def take(pointer)
      raise Failed, "libnfse gave no response" if pointer.null?

      JSON.parse(pointer.read_string.force_encoding(Encoding::UTF_8))
    ensure
      C.nfse_free(pointer) unless pointer.nil? || pointer.null?
    end
  end
end
