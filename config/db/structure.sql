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
INSERT INTO schema_migrations (filename) VALUES
('20261130000001_create_users.rb'),
('20261130000002_create_identities.rb');
