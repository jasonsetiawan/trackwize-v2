import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  // Flutter: `setUp`/`tearDown` run before/after every test in the file,
  // like pytest fixtures. Each test gets its own empty in-memory database.
  setUp(() => db = openTestDatabase(openingBalance: 0));
  tearDown(() => db.close());

  test('seeds the default categories in order', () async {
    final rows = await (db.select(
      db.categories,
    )..orderBy([(c) => OrderingTerm(expression: c.sortOrder)])).get();
    final expense = [
      for (final c in rows)
        if (c.kind == CategoryKind.expense) c.name,
    ];
    final income = [
      for (final c in rows)
        if (c.kind == CategoryKind.income) c.name,
    ];
    expect(expense, [
      'Food & Drinks',
      'Snacks',
      'Groceries',
      'Transport',
      'Housing',
      'Bills',
      'Entertainment',
      'Family',
      'Self',
      'Utilities',
      'Fees',
      'Other',
    ]);
    expect(income, ['Salary', 'Bonus', 'Interest', 'Gift', 'Other Income']);
  });

  test('Fees carries its system key', () async {
    final fees = await (db.select(
      db.categories,
    )..where((c) => c.systemKey.equals(CategorySystemKey.fees))).getSingle();
    expect(fees.name, 'Fees');
    expect(fees.kind, CategoryKind.expense);
  });

  test(
    'seeds Cash and BCA, in order, at zero, with icons and colours',
    () async {
      final accounts = await (db.select(
        db.accounts,
      )..orderBy([(a) => OrderingTerm(expression: a.sortOrder)])).get();
      expect(accounts.map((a) => (a.name, a.type)), [
        ('Cash', AccountType.cash),
        ('BCA', AccountType.bank),
      ]);
      for (final a in accounts) {
        expect(a.openingBalance, 0);
        expect(a.iconKey, a.type.defaultIconKey);
        expect(a.colorValue, a.type.defaultColorValue);
      }
    },
  );

  test('a new install is at schema version 3, with no budgets', () async {
    final row = await db.customSelect('PRAGMA user_version').getSingle();
    expect(row.read<int>('user_version'), 3);
    expect(await db.select(db.budgets).get(), isEmpty);
  });

  test('foreign keys are enforced', () async {
    final insert = db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: 1000,
            kind: CategoryKind.expense,
            accountId: 999,
            categoryId: 999,
            occurredAt: DateTime(2026, 12),
          ),
        );
    await expectLater(insert, throwsA(anything));
  });

  test('amount must be positive at the SQL level too', () async {
    final insert = db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: 0,
            kind: CategoryKind.expense,
            accountId: await cashAccountId(db),
            categoryId: await categoryId(db, 'Snacks'),
            occurredAt: DateTime(2026, 12),
          ),
        );
    await expectLater(insert, throwsA(anything));
  });
}
