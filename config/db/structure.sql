CREATE TABLE `schema_migrations`(`filename` varchar(255) NOT NULL PRIMARY KEY);
CREATE TABLE `users`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `email` varchar(255) NOT NULL UNIQUE,
  `password_digest` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL
);
CREATE TABLE `login_attempts`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `email` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL
);
CREATE INDEX `login_attempts_email_created_at_index` ON `login_attempts`(
  `email`,
  `created_at`
);
CREATE TABLE `identities`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `user_id` integer NOT NULL REFERENCES `users` ON DELETE CASCADE,
  `name` varchar(255) NOT NULL,
  `address` text DEFAULT('[]') NOT NULL, `document` varchar(255) NOT NULL,
  `document_kind` varchar(255) NOT NULL,
  `municipal_registration` varchar(255),
  `municipality_code` varchar(255) NOT NULL,
  `simples_nacional` varchar(255) NOT NULL,
  `special_regime` varchar(255) DEFAULT('0') NOT NULL,
  `logo_svg` text,
  `banking` text DEFAULT('{}') NOT NULL,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
);
CREATE INDEX `identities_user_id_index` ON `identities`(`user_id`);
CREATE TABLE `payers`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `user_id` integer NOT NULL REFERENCES `users` ON DELETE CASCADE,
  `name` varchar(255) NOT NULL,
  `document_kind` varchar(255) NOT NULL,
  `document` varchar(255),
  `no_nif_reason` varchar(255),
  `country` varchar(255) NOT NULL,
  `municipality_code` varchar(255),
  `postal_code` varchar(255),
  `city` varchar(255),
  `state_region` varchar(255),
  `street` varchar(255) NOT NULL,
  `number` varchar(255) NOT NULL,
  `complement` varchar(255),
  `district` varchar(255) NOT NULL,
  `phone` varchar(255),
  `email` varchar(255),
  `language` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
);
CREATE INDEX `payers_user_id_index` ON `payers`(`user_id`);
CREATE TABLE `invoices`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `user_id` integer NOT NULL REFERENCES `users` ON DELETE CASCADE,
  `identity_id` integer NOT NULL REFERENCES `identities`,
  `payer_id` integer NOT NULL REFERENCES `payers`,
  `number` integer NOT NULL,
  `issued_on` date NOT NULL,
  `due_on` date NOT NULL,
  `currency` varchar(255) NOT NULL,
  `language` varchar(255) NOT NULL,
  `items` text NOT NULL,
  `notes` text,
  `total_cents` integer NOT NULL,
  `pdf` blob NOT NULL,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
);
CREATE UNIQUE INDEX `invoices_identity_id_number_index` ON `invoices`(
  `identity_id`,
  `number`
);
CREATE INDEX `invoices_user_id_index` ON `invoices`(`user_id`);
CREATE TABLE `payments`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `user_id` integer NOT NULL REFERENCES `users` ON DELETE CASCADE,
  `identity_id` integer NOT NULL REFERENCES `identities`,
  `payer_id` integer REFERENCES `payers`,
  `invoice_id` integer UNIQUE REFERENCES `invoices`,
  `fiscal_statement_id` integer UNIQUE,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
);
CREATE INDEX `payments_user_id_index` ON `payments`(`user_id`);
CREATE TABLE `fiscal_statements`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `user_id` integer NOT NULL REFERENCES `users` ON DELETE CASCADE,
  `identity_id` integer NOT NULL REFERENCES `identities`,
  `payer_id` integer NOT NULL REFERENCES `payers`,
  `reused_from_id` integer REFERENCES `fiscal_statements`,
  `environment` varchar(255) NOT NULL,
  `serie` varchar(255) NOT NULL,
  `n_dps` varchar(255) NOT NULL,
  `dps_id` varchar(255) NOT NULL UNIQUE,
  `status` varchar(255) NOT NULL,
  `competence` date NOT NULL,
  `amount` varchar(255) NOT NULL,
  `description` text,
  `content` text NOT NULL,
  `unsigned_xml` text NOT NULL,
  `signed_xml` text,
  `chave_acesso` varchar(255),
  `nfse_number` integer,
  `nfse_xml` text,
  `danfse_pdf` blob,
  `messages` text,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
);
CREATE UNIQUE INDEX `fiscal_statements_identity_id_serie_n_dps_index` ON `fiscal_statements`(
  `identity_id`,
  `serie`,
  `n_dps`
);
CREATE INDEX `fiscal_statements_user_id_index` ON `fiscal_statements`(
  `user_id`
);
INSERT INTO schema_migrations (filename) VALUES
('20261130000001_create_users.rb'),
('20261130000002_create_identities.rb'),
('20261130000003_create_payers.rb'),
('20261130000004_create_invoices_and_payments.rb'),
('20261130000005_create_fiscal_statements.rb');
