# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  # A DANFSe as the agent sends it: base64 PDF bytes, ready to store.
  module DanfsePdf
    # Decodes a DANFSe the agent sent.
    #
    # @param b64 [String, nil] the PDF in strict base64 (the agent's pdf_b64)
    # @param errors [FieldErrors] collects danfse_pdf_b64's problem, if any
    # @return [Sequel::SQL::Blob, nil] the PDF for the danfse_pdf column, or
    #   nil when it is not a PDF
    def self.decode(b64, errors)
      # Strict base64 ("m0"): the agent never wraps lines, and a lenient
      # decode would accept anything.
      pdf = b64.to_s.unpack1("m0")
      return Sequel.blob(pdf) if pdf.start_with?("%PDF-")

      errors.add(:danfse_pdf_b64, :invalid_option)
      nil
    rescue ArgumentError
      errors.add(:danfse_pdf_b64, :invalid_option)
      nil
    end
  end
end
