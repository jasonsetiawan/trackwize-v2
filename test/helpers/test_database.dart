import 'package:drift/native.dart';
import 'package:trackwize/core/db/app_database.dart';

/// A fresh, seeded database that lives only in memory. Close it in
/// `tearDown`.
AppDatabase openTestDatabase() => AppDatabase(NativeDatabase.memory());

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
