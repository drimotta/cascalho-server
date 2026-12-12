# SPDX-License-Identifier: AGPL-3.0-only
# auto_register: false
# frozen_string_literal: true

require "hanami/action"
require "dry/monads"
require "json"

module Cascalho
  # Every API action: JSON in and out, a signed-in user unless the action
  # says otherwise, and error messages in the client's language.
  class Action < Hanami::Action
    include Dry::Monads[:result]
    include Deps["i18n", "repos.user_repo"]

    before :require_json
    before :authenticate!

    # Lets the action run without a signed-in user.
    def self.public! = @public = true

    def self.public? = @public == true

    private

    # The signed-in user, set by authenticate! (actions are frozen, so it
    # lives in the request).
    def current_user(request) = request.env["cascalho.user"]

    def require_json(request, response)
      return if %w[GET HEAD DELETE].include?(request.request_method)
      return if request.body.nil? || request.content_length.to_i.zero?
      return if request.media_type == "application/json"

      fail_with(request, response, 415, :unsupported_media_type)
    end

    def authenticate!(request, response)
      return if self.class.public?

      id = request.session[:user_id]
      request.env["cascalho.user"] = id && user_repo.find(id)
      fail_with(request, response, 401, :unauthenticated) unless current_user(request)
    end

    # The best locale the client accepts, or pt-BR.
    def locale(request)
      accepted = request.get_header("HTTP_ACCEPT_LANGUAGE").to_s.split(",").map { _1.split(";").first.strip }
      accepted.each do |tag|
        match = App::LOCALES.find { _1.to_s.casecmp?(tag) } ||
          App::LOCALES.find { _1.to_s.split("-").first.casecmp?(tag.split("-").first) }
        return match if match
      end
      :"pt-BR"
    end

    def t(request, key, **options) = i18n.translate(key, locale: locale(request), **options)

    # Halts with {"error": {"code", "message"}} plus any details.
    def fail_with(request, response, status, code, **details)
      body = {error: {code: code.to_s, message: t(request, "errors.#{code}")}.merge(details)}
      response.format = :json
      halt status, JSON.generate(body)
    end

    # 422 with every field problem, translated.
    def invalid(request, response, fields)
      translated = fields.to_h do |field, problems|
        [field, problems.map { |p| p.merge(message: t(request, "errors.fields.#{p[:code]}", **p.except(:code))) }]
      end
      fail_with(request, response, 422, :invalid, fields: translated)
    end

    # Renders a Failure from an operation, or returns the Success value.
    def unwrap(request, response, result)
      case result
      in Success(value) then value
      in Failure(:not_found) then fail_with(request, response, 404, :not_found)
      in Failure(:invalid, fields) then invalid(request, response, fields)
      in Failure(code, Hash => details) then fail_with(request, response, status_of(code), code, **details)
      in Failure(code) then fail_with(request, response, status_of(code), code)
      end
    end

    # Failures that are about the state of a record, not the request.
    CONFLICTS = %i[outcome_pending already_settled not_discardable not_authorized].freeze

    def status_of(code) = CONFLICTS.include?(code) ? 409 : 422

    def not_found(request, response) = fail_with(request, response, 404, :not_found)

    # A record as JSON: without its owner, with times in ISO 8601.
    def public_fields(record)
      record.except(:user_id).transform_values { _1.respond_to?(:iso8601) ? _1.iso8601 : _1 }
    end

    def payer_json(payer) = public_fields(payer).merge(address_lines: Taker.address_lines(payer))

    # A statement as JSON; with nfse, also the summary read from its DPS.
    def statement_json(statement, nfse: nil)
      json = public_fields(statement.except(:content, :unsigned_xml, :nfse_xml, :signed_xml, :danfse_pdf))
      json[:xml] = statement[:xml] || statement[:unsigned_xml] if statement[:xml] || statement[:unsigned_xml]
      json[:summary] = statement[:summary] || (nfse && json[:xml] && nfse.dps_summary(json[:xml]))
      json.compact
    end

    def render(response, body, status: 200)
      response.format = :json
      response.status = status
      response.body = JSON.generate(body)
    end
  end
end
