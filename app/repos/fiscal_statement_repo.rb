# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

module Cascalho
  module Repos
    class FiscalStatementRepo < Cascalho::DB::Repo
      include Owned

      # Outcomes not known yet: a new DPS waits until they are settled.
      PENDING = %w[sent unknown].freeze
      SETTLED = %w[authorized rejected].freeze

      # Every column but the documents, which are read one at a time.
      COLUMNS = %i[id user_id identity_id payer_id reused_from_id environment serie n_dps dps_id status
        competence amount description chave_acesso nfse_number messages created_at updated_at].freeze

      def pending(identity_id) = table.where(identity_id:, status: PENDING).order(:id).one&.to_h

      def with_documents(user_id, id)
        row = table.select_append(:content, :unsigned_xml, :signed_xml, :nfse_xml)
          .where(user_id:, id: id.to_i).one
        row && decode(row)
      end

      # The NFS-e of an identity's authorized statements, newest first.
      def authorized_nfse(user_id, identity_id)
        fiscal_statements.where(user_id:, identity_id: identity_id.to_i, status: "authorized")
          .order(Sequel.desc(:id)).select(:nfse_xml).to_a.map(&:nfse_xml).compact
      end

      def document(user_id, id, column)
        fiscal_statements.where(user_id:, id: id.to_i).select(column).one&.public_send(column)
      end

      # A statement nobody signed yet: gone, with nothing reusing it.
      def delete(user_id, id)
        fiscal_statements.where(reused_from_id: id.to_i).update(reused_from_id: nil)
        fiscal_statements.where(user_id:, id: id.to_i).delete
      end

      def transaction(&) = fiscal_statements.transaction(&)

      private

      # The columns, and danfse: whether a DANFSe is stored, read without
      # loading the PDF itself.
      def table = fiscal_statements.select(*COLUMNS).select_append { danfse_pdf.not(nil).as(:danfse) }
      def json_columns = %i[content messages]

      # SQLite answers the danfse test with 0 or 1.
      def decode(row)
        h = super
        h[:danfse] = [true, 1].include?(h[:danfse]) if h.key?(:danfse)
        h
      end
    end
  end
end
