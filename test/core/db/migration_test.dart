import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';

import '../../helpers/v1_database.dart';

void main() {
  group('v1 → v2', () {
    late AppDatabase db;

    setUp(() => db = openV1Database());
    tearDown(() => db.close());

    test('keeps every row and sets the version to 2', () async {
      final accounts = await db.select(db.accounts).get();
      expect(accounts.map((a) => a.name), ['Cash', 'Mandiri', 'GoPay']);
      expect(accounts.first.openingBalance, 50000);
      expect(await db.select(db.transactions).get(), hasLength(1));
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 2);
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
}
