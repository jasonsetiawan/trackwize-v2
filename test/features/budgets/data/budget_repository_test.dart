import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/budgets/data/budget_repository.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late BudgetRepository budgets;
  late int snacks;
  late int groceries;

  final oct = Month(2026, 10);
  final nov = Month(2026, 11);
  final dec = Month(2026, 12);

  setUp(() async {
    db = openTestDatabase();
    budgets = BudgetRepository(db);
    snacks = await categoryId(db, 'Snacks');
    groceries = await categoryId(db, 'Groceries');
  });
  tearDown(() => db.close());

  test('a category starts with no budget', () async {
    expect(await budgets.amountFor(snacks, dec), isNull);
    expect(await budgets.watchMonth(dec).first, isEmpty);
  });

  test('a budget repeats every month from its start', () async {
    await budgets.setBudget(snacks, 150000, from: nov);
    expect(await budgets.amountFor(snacks, oct), isNull);
    expect(await budgets.amountFor(snacks, nov), 150000);
    expect(await budgets.amountFor(snacks, Month(2027, 6)), 150000);
  });

  test('a change applies from its month; earlier months keep theirs', () async {
    await budgets.setBudget(snacks, 150000, from: oct);
    await budgets.setBudget(snacks, 200000, from: dec);
    expect(await budgets.amountFor(snacks, nov), 150000);
    expect(await budgets.amountFor(snacks, dec), 200000);
  });

  test('clearing ends it from that month only', () async {
    await budgets.setBudget(snacks, 150000, from: oct);
    await budgets.setBudget(snacks, null, from: dec);
    expect(await budgets.amountFor(snacks, nov), 150000);
    expect(await budgets.amountFor(snacks, dec), isNull);
    expect(await budgets.watchMonth(dec).first, isEmpty);
  });

  test('a second change in the same month replaces the first', () async {
    await budgets.setBudget(snacks, 150000, from: dec);
    await budgets.setBudget(snacks, 175000, from: dec);
    expect(await budgets.amountFor(snacks, dec), 175000);
    expect(await db.select(db.budgets).get(), hasLength(1));
  });

  test('saving the same amount again adds no row', () async {
    await budgets.setBudget(snacks, 150000, from: nov);
    await budgets.setBudget(snacks, 150000, from: dec);
    await budgets.setBudget(groceries, null, from: dec);
    expect(await db.select(db.budgets).get(), hasLength(1));
  });

  test('watchMonth lists budgeted categories in their order', () async {
    await budgets.setBudget(groceries, 800000, from: nov);
    await budgets.setBudget(snacks, 150000, from: dec);
    final inDec = await budgets.watchMonth(dec).first;
    expect(inDec.map((r) => (r.$1.name, r.$2)), [
      ('Snacks', 150000),
      ('Groceries', 800000),
    ]);
    final inNov = await budgets.watchAmounts(nov).first;
    expect(inNov, {groceries: 800000});
  });

  test('refuses amounts of Rp 0 or less, and income categories', () async {
    for (final amount in [0, -5000]) {
      await expectLater(
        budgets.setBudget(snacks, amount, from: dec),
        throwsA(isA<ValidationException>()),
      );
    }
    await expectLater(
      budgets.setBudget(await categoryId(db, 'Salary'), 1000, from: dec),
      throwsA(isA<ValidationException>()),
    );
    expect(await db.select(db.budgets).get(), isEmpty);
  });
}
