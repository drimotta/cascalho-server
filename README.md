# cascalho-server

The API behind Cascalho: identities, payers, invoices, fiscal statements
(NFS-e) and the payments that pair them. Hanami 3 with SQLite. It builds
each DPS with libnfse (loaded through the `ffi` gem, built without the
token, so no OpenSSL) and renders invoices by running invoice-cli. It never
holds a certificate: nfse-agent signs and submits on the user's Mac, and
the web app carries the DPS to the agent and the result back here.

## Development

The sibling checkouts sit next to this one: `../libnfse`, `../invoice-cli`,
`../nfse-cli`, `../cascalho-web`.

```bash
bundle install
make -C ../libnfse server-lib        # the token-less libnfse
bundle exec hanami db migrate
bin/cascalho user create you@example.com   # asks for the password
bin/dev
```

There is no sign-up: users are made with `bin/cascalho user create`.
Settings come from the environment (`.env` in development): `DATABASE_URL`,
`SESSION_SECRET` (64 characters or more), `NFSE_ENVIRONMENT` (`staging`,
the RFB's produção restrita, or `production`), and `INVOICE_CLI` and
`LIBNFSE` when they are not in `vendor/` or the sibling checkouts.

## API

JSON under `/api`, with a session cookie. Messages come in the language of
`Accept-Language` (pt-BR, the default, en-US or es-LA). Bad input is a 422
with every problem by field: `{"error": {"code": "invalid", "fields":
{"amount": [{"code", "message"}]}}}`.

- `POST /session`, `GET /session`, `DELETE /session`
- `/identities` and `/payers`: index, create, show, `PATCH` to update
- `POST /invoices`, `GET /invoices/:id`, `GET /invoices/:id/pdf`
- `GET /dps_schema`: the DPS layout of this deployment's environment, what
  libnfse fills in (`generated`) and what the server fills in (`filled`)
- `POST /fiscal_statements` builds and numbers a DPS from the identity, the
  payer, `amount`, `competence` and the other DPS fields in `content`;
  `invoice_id` puts it in that invoice's payment and `reuse_id` starts from
  an earlier statement. It answers with the unsigned XML and the summary
  the agent's PIN dialog shows.
- `POST /fiscal_statements/:id/outcome` records what the agent reported:
  `sent`, `authorized` (`chave_acesso`, `nfse_xml`, `danfse_pdf_b64`),
  `rejected` (`messages`) or `unknown` (`signed_xml`). While one DPS of an
  identity is sent or unknown, a new one is refused (409, `outcome_pending`)
  until it is looked up and settled.
- `GET /fiscal_statements`, `/fiscal_statements/:id`, `.../danfse`, `.../nfse`.
  A statement's `danfse` says whether its PDF is stored: the agent fetches
  it from ADN after the NFS-e, and that fetch can fail.
- `PUT /fiscal_statements/:id/danfse` with `danfse_pdf_b64` stores a DANFSe
  fetched later; only an authorized statement takes one (409,
  `not_authorized`).
- `GET /payments?month=2026-11&identity_id=&payer_id=&status=` (`complete`,
  `missing_invoice`, `missing_nfse`), `GET /payments/:id`, and
  `POST /payments/:id/combine` with `payment_id`, the missing half

A DPS is numbered by the second it is built in Brasília: `serie` is the
year and `nDPS` is `MMDDHHmmSS`. When that second is taken for the
identity, the next free second is used.

## Tests

```bash
make test
```

Minitest with rack-test. The tests build the real `../invoice-cli` and
`../nfse-cli` to check the server against them (the DPS must be byte for
byte nfse-cli's), and skip those checks when Go or cargo is missing.

## Deploying

```bash
bin/deploy staging        # or production
bin/deploy staging --rollback
```

`bin/deploy` builds a tarball of the committed code with libnfse for Debian
12 (`cargo zigbuild`, glibc 2.36), invoice-cli for linux-amd64 and the web
app, copies it to the server and runs `bin/install-release` there. That
unpacks it into `releases/<time>`, checks that it loads libnfse and runs
invoice-cli, backs the database up, migrates, points `current` at it and
restarts. `config/deploy/` has the settings example, the systemd unit and
the nginx site, which are installed once by hand.

## License

AGPL-3.0-only. See `LICENSE`. If you run a modified version for others, you
must offer them its source.
