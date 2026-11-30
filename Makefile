# SPDX-License-Identifier: AGPL-3.0-only
# make test builds the token-less libnfse from ../libnfse, then runs every
# test. The invoice-cli and nfse-cli checks build ../invoice-cli and
# ../nfse-cli themselves, and skip when Go or cargo is missing.
.PHONY: test libnfse lint

test: libnfse
	bundle exec rake test

libnfse:
	$(MAKE) -C ../libnfse server-lib
