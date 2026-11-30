# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "rexml/document"

module Cascalho
  # Keeps the drawing of an uploaded SVG and drops anything that can run
  # code or reach outside it: scripts, event handlers, foreign content,
  # images, and links or styles pointing elsewhere.
  module SvgSanitizer
    class Invalid < StandardError; end

    MAX_BYTES = 256 * 1024

    ELEMENTS = %w[
      svg g defs title desc path rect circle ellipse line polyline polygon text tspan
      linearGradient radialGradient stop clipPath mask pattern symbol use
    ].freeze

    ATTRIBUTES = %w[
      xmlns xmlns:xlink version width height viewBox preserveAspectRatio x y x1 y1 x2 y2
      cx cy r rx ry d points transform fill fill-opacity fill-rule stroke stroke-width
      stroke-opacity stroke-linecap stroke-linejoin stroke-dasharray stroke-miterlimit opacity
      font-family font-size font-weight font-style text-anchor dominant-baseline letter-spacing
      offset stop-color stop-opacity gradientUnits gradientTransform spreadMethod fx fy
      clip-path clipPathUnits mask maskUnits patternUnits id class style href xlink:href
    ].freeze

    # Links are unwrapped: their drawing stays, the link goes.
    UNWRAP = %w[a switch].freeze

    module_function

    # The cleaned SVG text; raises Invalid when it is not an SVG document.
    def call(text)
      raise Invalid, "too large" if text.bytesize > MAX_BYTES

      doc = REXML::Document.new(text)
      root = doc.root
      raise Invalid, "not an SVG" unless root&.name == "svg"

      clean(root)
      out = +""
      REXML::Formatters::Default.new.write(root, out)
      out
    rescue REXML::ParseException => e
      raise Invalid, e.message
    end

    def clean(element)
      element.attributes.each_attribute.to_a.each do |attr|
        element.delete_attribute(attr.expanded_name) unless safe_attribute?(attr)
      end
      element.elements.to_a.each do |child|
        if UNWRAP.include?(child.name)
          child.elements.to_a.each { |grandchild| element.insert_before(child, grandchild) }
          element.delete_element(child)
        end
      end
      element.elements.to_a.each do |child|
        ELEMENTS.include?(child.name) ? clean(child) : element.delete_element(child)
      end
      element.texts.each { |t| t.remove } if element.name == "svg"
    end

    def safe_attribute?(attr)
      name = attr.expanded_name
      value = attr.value.to_s
      return false unless ATTRIBUTES.include?(name)
      return value.start_with?("#") if %w[href xlink:href].include?(name)
      return false if value.match?(/url\(\s*['"]?(?!#)|javascript:|expression\(|@import/i)

      true
    end
  end
end
