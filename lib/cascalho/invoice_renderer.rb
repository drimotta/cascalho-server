# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "json"
require "open3"
require "timeout"

module Cascalho
  # Runs invoice-cli: params JSON on stdin, the PDF on stdout. A process per
  # invoice keeps Go's runtime out of the Ruby server.
  class InvoiceRenderer
    # invoice-cli refused the params: {field => [message]}.
    class Invalid < StandardError
      attr_reader :fields

      def initialize(fields)
        @fields = fields
        super("invalid invoice params")
      end
    end

    class Failed < StandardError; end

    def initialize(binary:, timeout: 30)
      @binary = binary
      @timeout = timeout
    end

    def call(params)
      out, err, status = Timeout.timeout(@timeout) do
        Open3.capture3(@binary, "-json-errors", stdin_data: JSON.generate(params), binmode: true)
      end
      return out.b if status.success?

      problems = JSON.parse(err).dig("error", "problems") if status.exitstatus == 2
      raise Invalid, problems.group_by { _1["field"] }.transform_values { |ps| ps.map { _1["message"] } } if problems

      raise Failed, "#{@binary} exited with #{status.exitstatus}: #{err.strip}"
    rescue JSON::ParserError
      raise Failed, "#{@binary} exited with #{status.exitstatus}: #{err.strip}"
    rescue Errno::ENOENT
      raise Failed, "#{@binary} not found"
    end
  end
end
