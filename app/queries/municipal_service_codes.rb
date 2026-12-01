# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

require "rexml/document"

module Cascalho
  module Queries
    # The municipal service codes (cTribMun) an identity's authorized NFS-e
    # took for a national one (cTribNac), newest first, each once, with the
    # municipality's own name for it (xTribMun) and the municipality where
    # the ISSQN was due (cLocIncid), as the NFS-e has them. The NFS-e
    # Nacional has no API that lists the codes a municipality accepts: its
    # parametros_municipais answers for one code at a time.
    class MunicipalServiceCodes
      include Deps["repos.fiscal_statement_repo"]

      def list(user_id, identity_id, c_trib_nac)
        seen = {}
        fiscal_statement_repo.authorized_nfse(user_id, identity_id).each do |xml|
          inf = infnfse(xml) or next
          next unless text(inf, ".//*[local-name()='cServ']/*[local-name()='cTribNac']") == c_trib_nac

          code = text(inf, ".//*[local-name()='cServ']/*[local-name()='cTribMun']")
          next if code.nil? || seen.key?(code)

          seen[code] = {code:, description: text(inf, "*[local-name()='xTribMun']"),
                        municipality_code: text(inf, "*[local-name()='cLocIncid']")}
        end
        seen.values
      end

      private

      def infnfse(xml)
        REXML::XPath.first(REXML::Document.new(xml), "//*[local-name()='infNFSe']")
      rescue REXML::ParseException
        nil
      end

      def text(node, path) = REXML::XPath.first(node, path)&.text&.strip
    end
  end
end
