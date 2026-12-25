/// Frozen snapshots of each released schema, exactly as SQLite stored them
/// (`SELECT sql FROM sqlite_master`). Migration tests build an old database
/// from these, then open it with today's code.
///
/// Never edit a snapshot: it records what is on phones. When schemaVersion
/// goes up, add the new version's list here.
library;

/// Schema v1 (M2).
const schemaV1 = [
  '''CREATE TABLE "accounts" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL UNIQUE, "type" TEXT NOT NULL, "opening_balance" INTEGER NOT NULL DEFAULT 0, "sort_order" INTEGER NOT NULL DEFAULT 0, "is_archived" INTEGER NOT NULL DEFAULT 0 CHECK ("is_archived" IN (0, 1)), "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)))''',
  '''CREATE TABLE "categories" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL UNIQUE, "kind" TEXT NOT NULL, "icon_key" TEXT NOT NULL, "color_value" INTEGER NOT NULL, "sort_order" INTEGER NOT NULL DEFAULT 0, "is_archived" INTEGER NOT NULL DEFAULT 0 CHECK ("is_archived" IN (0, 1)), "system_key" TEXT NULL UNIQUE, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)))''',
  '''CREATE TABLE "transactions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "amount" INTEGER NOT NULL CHECK("amount" > 0), "kind" TEXT NOT NULL, "account_id" INTEGER NOT NULL REFERENCES accounts (id) ON DELETE RESTRICT, "category_id" INTEGER NOT NULL REFERENCES categories (id) ON DELETE RESTRICT, "occurred_at" INTEGER NOT NULL, "note" TEXT NULL, "source" TEXT NOT NULL DEFAULT 'manual', "raw_payload" TEXT NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), "updated_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)))''',
  '''CREATE TABLE "transfers" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "amount" INTEGER NOT NULL CHECK("amount" > 0), "fee" INTEGER NOT NULL DEFAULT 0 CHECK("fee" >= 0), "from_account_id" INTEGER NOT NULL REFERENCES accounts (id) ON DELETE RESTRICT, "to_account_id" INTEGER NOT NULL REFERENCES accounts (id) ON DELETE RESTRICT, "fee_transaction_id" INTEGER NULL REFERENCES transactions (id) ON DELETE RESTRICT, "occurred_at" INTEGER NOT NULL, "note" TEXT NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), "updated_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), CHECK (from_account_id <> to_account_id))''',
  'CREATE INDEX transactions_occurred_at ON transactions (occurred_at)',
  'CREATE INDEX transactions_category_id ON transactions (category_id)',
  'CREATE INDEX transactions_account_id ON transactions (account_id)',
  'CREATE INDEX transfers_occurred_at ON transfers (occurred_at)',
];

/// Schema v2 (M3): accounts gain `icon_key` and `color_value`.
const schemaV2 = [
  '''CREATE TABLE "accounts" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL UNIQUE, "type" TEXT NOT NULL, "opening_balance" INTEGER NOT NULL DEFAULT 0, "sort_order" INTEGER NOT NULL DEFAULT 0, "is_archived" INTEGER NOT NULL DEFAULT 0 CHECK ("is_archived" IN (0, 1)), "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), "icon_key" TEXT NOT NULL DEFAULT 'account_balance_wallet', "color_value" INTEGER NOT NULL DEFAULT 4287333769)''',
  '''CREATE TABLE "categories" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL UNIQUE, "kind" TEXT NOT NULL, "icon_key" TEXT NOT NULL, "color_value" INTEGER NOT NULL, "sort_order" INTEGER NOT NULL DEFAULT 0, "is_archived" INTEGER NOT NULL DEFAULT 0 CHECK ("is_archived" IN (0, 1)), "system_key" TEXT NULL UNIQUE, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)))''',
  '''CREATE TABLE "transactions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "amount" INTEGER NOT NULL CHECK("amount" > 0), "kind" TEXT NOT NULL, "account_id" INTEGER NOT NULL REFERENCES accounts (id) ON DELETE RESTRICT, "category_id" INTEGER NOT NULL REFERENCES categories (id) ON DELETE RESTRICT, "occurred_at" INTEGER NOT NULL, "note" TEXT NULL, "source" TEXT NOT NULL DEFAULT 'manual', "raw_payload" TEXT NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), "updated_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)))''',
  '''CREATE TABLE "transfers" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "amount" INTEGER NOT NULL CHECK("amount" > 0), "fee" INTEGER NOT NULL DEFAULT 0 CHECK("fee" >= 0), "from_account_id" INTEGER NOT NULL REFERENCES accounts (id) ON DELETE RESTRICT, "to_account_id" INTEGER NOT NULL REFERENCES accounts (id) ON DELETE RESTRICT, "fee_transaction_id" INTEGER NULL REFERENCES transactions (id) ON DELETE RESTRICT, "occurred_at" INTEGER NOT NULL, "note" TEXT NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), "updated_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), CHECK (from_account_id <> to_account_id))''',
  'CREATE INDEX transactions_occurred_at ON transactions (occurred_at)',
  'CREATE INDEX transactions_category_id ON transactions (category_id)',
  'CREATE INDEX transactions_account_id ON transactions (account_id)',
  'CREATE INDEX transfers_occurred_at ON transfers (occurred_at)',
];
