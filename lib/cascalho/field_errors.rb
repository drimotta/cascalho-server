# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  # Field problems collected by a validation: field => [code, ...]. The
  # codes are translated under errors.fields.<code>.
  class FieldErrors
    def initialize = @errors = Hash.new { |h, k| h[k] = [] }

    def add(field, code, **details)
      @errors[field.to_s] << {code: code.to_s, **details}
      self
    end

    def required(field, value)
      add(field, :required) if value.nil? || value.to_s.strip.empty?
    end

    def empty? = @errors.empty?

    def to_h = @errors.to_h { |k, v| [k, v.dup] }
  end
end
