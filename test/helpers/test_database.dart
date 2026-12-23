import 'package:drift/native.dart';
import 'package:trackwize/core/db/app_database.dart';

/// What the seeded Cash and BCA hold in a test database: Rp 10.000.000.
const int testOpeningBalance = 10000000;

/// A fresh, seeded database that lives only in memory. Close it in
/// `tearDown`.
///
/// The seeded Cash and BCA start with [openingBalance] (Rp 10.000.000 unless
/// given), so tests can add expenses without the balance rule (M5a: no
/// account but a credit card may go below Rp 0) blocking them. Tests about
/// balances pass 0 to start from empty accounts, like a new install.
AppDatabase openTestDatabase({int openingBalance = testOpeningBalance}) {
  final db = AppDatabase(NativeDatabase.memory());
  if (openingBalance != 0) {
    // Flutter (drift): the database opens and seeds itself lazily, on the
    // first query, so this update runs after the seed. `customStatement`
    // runs plain SQL; awaiting it isn't needed, as drift runs statements
    // in the order they were sent.
    db.customStatement('UPDATE accounts SET opening_balance = ?', [
      openingBalance,
    ]);
  }
  return db;
}

/// Looks up a seeded category's id by name.
Future<int> categoryId(AppDatabase db, String name) async {
  final row = await (db.select(
    db.categories,
  )..where((c) => c.name.equals(name))).getSingle();
  return row.id;
}

/// The seeded Cash account's id.
Future<int> cashAccountId(AppDatabase db) => _accountId(db, 'Cash');

/// The seeded BCA (bank) account's id.
Future<int> bcaAccountId(AppDatabase db) => _accountId(db, 'BCA');

Future<int> _accountId(AppDatabase db, String name) async {
  final row = await (db.select(
    db.accounts,
  )..where((a) => a.name.equals(name))).getSingle();
  return row.id;
}
