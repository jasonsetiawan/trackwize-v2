import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';

import '../../helpers/v1_database.dart';
import '../../helpers/v2_database.dart';

void main() {
  group('v1 → v2', () {
    late AppDatabase db;

    setUp(() => db = openV1Database());
    tearDown(() => db.close());

    test('keeps every row and walks up to the latest version', () async {
      final accounts = await db.select(db.accounts).get();
      expect(accounts.map((a) => a.name), ['Cash', 'Mandiri', 'GoPay']);
      expect(accounts.first.openingBalance, 50000);
      expect(await db.select(db.transactions).get(), hasLength(1));
      expect(await userVersion(db), db.schemaVersion);
    });

    test('gives each existing account its type\'s icon and colour', () async {
      final byName = {
        for (final a in await db.select(db.accounts).get()) a.name: a,
      };
      for (final (name, type) in [
        ('Cash', AccountType.cash),
        ('Mandiri', AccountType.bank),
        ('GoPay', AccountType.ewallet),
      ]) {
        expect(byName[name]!.iconKey, type.defaultIconKey, reason: name);
        expect(byName[name]!.colorValue, type.defaultColorValue, reason: name);
      }
    });

    test('does not add the seeded BCA account', () async {
      final names = (await db.select(db.accounts).get()).map((a) => a.name);
      expect(names, isNot(contains('BCA')));
    });

    test('ends with the same accounts table as a new install', () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      expect(await columns(db, 'accounts'), await columns(fresh, 'accounts'));
    });
  });

  group('v2 → v3', () {
    late AppDatabase db;

    setUp(() => db = openV2Database());
    tearDown(() => db.close());

    test('keeps every row and sets the version to 3', () async {
      expect((await db.select(db.accounts).get()).map((a) => a.name), [
        'Cash',
        'BCA',
      ]);
      expect((await db.select(db.categories).get()).map((c) => c.name), [
        'Snacks',
        'Fees',
      ]);
      expect(await db.select(db.transactions).get(), hasLength(1));
      expect(await userVersion(db), 3);
    });

    test('adds an empty budgets table', () async {
      expect(await db.select(db.budgets).get(), isEmpty);
    });

    test('ends with the same budgets table as a new install', () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      expect(await columns(db, 'budgets'), await columns(fresh, 'budgets'));
      expect(await schemaSql(db), await schemaSql(fresh));
    });

    test('budgets work after the upgrade', () async {
      await db
          .into(db.budgets)
          .insert(
            BudgetsCompanion.insert(
              categoryId: 1,
              fromMonth: 202612,
              amount: const Value(150000),
            ),
          );
      expect((await db.select(db.budgets).getSingle()).amount, 150000);
    });
  });
}

Future<int> userVersion(AppDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

/// Every table's and index's SQL, to compare an upgraded file with a new one.
Future<List<String>> schemaSql(AppDatabase db) async {
  final rows = await db
      .customSelect(
        'SELECT sql FROM sqlite_master WHERE sql IS NOT NULL '
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  return [for (final r in rows) r.read<String>('sql')];
}
