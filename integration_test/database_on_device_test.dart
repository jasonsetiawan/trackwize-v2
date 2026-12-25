import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:trackwize/core/db/app_database.dart';

import '../test/helpers/v1_database.dart';
import '../test/helpers/v2_database.dart';

// Flutter: tests in integration_test/ run inside the real app on a phone,
// not in the desktop test runner like test/. Here that means Android's own
// SQLite library, a real database file and drift's background isolate.
//
// Run with: flutter test integration_test -d <device id>
// (CI doesn't run these: it has no phone.)
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;

  // A throwaway folder in the app's cache, so this never touches the real
  // `trackwize.sqlite`.
  setUp(() => dir = Directory.systemTemp.createTempSync('db_check_'));
  tearDown(() => dir.deleteSync(recursive: true));

  AppDatabase openFile() => AppDatabase(
    driftDatabase(
      name: 'check',
      native: DriftNativeOptions(databaseDirectory: () async => dir),
    ),
  );

  test('a database file is created, seeded and survives reopening', () async {
    var db = openFile();
    final accounts = await db.select(db.accounts).get();
    expect(accounts.map((a) => a.name), ['Cash', 'BCA']);

    final snacks = await (db.select(
      db.categories,
    )..where((c) => c.name.equals('Snacks'))).getSingle();
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: 18000,
            kind: CategoryKind.expense,
            accountId: accounts.first.id,
            categoryId: snacks.id,
            occurredAt: DateTime(2026, 12, 20, 9, 30),
          ),
        );
    await db.close();

    db = openFile();
    final saved = await db.select(db.transactions).getSingle();
    expect(saved.amount, 18000);
    expect(saved.occurredAt, DateTime(2026, 12, 20, 9, 30));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);
    await db.close();
  });

  test('a v1 database upgrades to the latest version on the phone', () async {
    final db = openV1Database();
    final accounts = await db.select(db.accounts).get();
    expect(accounts.map((a) => (a.name, a.iconKey)), [
      ('Cash', AccountType.cash.defaultIconKey),
      ('Mandiri', AccountType.bank.defaultIconKey),
      ('GoPay', AccountType.ewallet.defaultIconKey),
    ]);
    expect(await db.select(db.transactions).get(), hasLength(1));
    final upgraded = await columns(db, 'accounts');
    // Close before opening another: drift warns (in debug builds) when two
    // instances of one database class are open at the same time.
    await db.close();

    final fresh = openFile();
    expect(upgraded, await columns(fresh, 'accounts'));
    await fresh.close();
  });

  test('a v2 database gains the budgets table on the phone', () async {
    final db = openV2Database();
    expect(await db.select(db.transactions).get(), hasLength(1));
    expect(await db.select(db.budgets).get(), isEmpty);
    final upgraded = await columns(db, 'budgets');
    await db.close();

    final fresh = openFile();
    expect(upgraded, await columns(fresh, 'budgets'));
    await fresh.close();
  });
}
