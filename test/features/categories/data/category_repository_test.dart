import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/budgets/data/budget_repository.dart';
import 'package:trackwize/features/categories/data/category_repository.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late CategoryRepository categories;

  setUp(() {
    db = openTestDatabase();
    categories = CategoryRepository(db);
  });
  tearDown(() => db.close());

  test('filters by kind', () async {
    final income = await categories.watchAll(kind: CategoryKind.income).first;
    expect(income.map((c) => c.name), [
      'Salary',
      'Bonus',
      'Interest',
      'Gift',
      'Other Income',
    ]);
  });

  test('finds Fees by its system key', () async {
    final fees = await categories.getBySystemKey(CategorySystemKey.fees);
    expect(fees.name, 'Fees');
  });

  test('adds a category at the end of its kind', () async {
    final id = await categories.add(
      name: 'Coffee',
      kind: CategoryKind.expense,
      iconKey: 'coffee',
      colorValue: 0xFF795548,
    );
    final coffee = await categories.getById(id);
    expect(coffee!.sortOrder, 12);
    final expense = await categories.watchAll(kind: CategoryKind.expense).first;
    expect(expense.last.name, 'Coffee');
  });

  test('rejects blank and duplicate names', () async {
    for (final name in ['', 'Snacks']) {
      await expectLater(
        categories.add(
          name: name,
          kind: CategoryKind.expense,
          iconKey: 'x',
          colorValue: 0,
        ),
        throwsA(isA<ValidationException>()),
      );
    }
  });

  test('archived categories are hidden unless asked for', () async {
    final snacks = await categoryId(db, 'Snacks');
    await categories.setArchived(snacks, archived: true);
    final visible = await categories.watchAll().first;
    expect(visible.map((c) => c.name), isNot(contains('Snacks')));
    final all = await categories.watchAll(includeArchived: true).first;
    expect(all.map((c) => c.name), contains('Snacks'));

    await categories.setArchived(snacks, archived: false);
    final restored = await categories.watchAll().first;
    expect(restored.map((c) => c.name), contains('Snacks'));
  });

  group('update', () {
    test('renames and restyles, keeping the kind', () async {
      final snacks = await categoryId(db, 'Snacks');
      await categories.update(
        snacks,
        name: '  Jajan ',
        iconKey: 'coffee',
        colorValue: 0xFFA1887F,
      );
      final row = await categories.getById(snacks);
      expect(row!.name, 'Jajan');
      expect(row.iconKey, 'coffee');
      expect(row.colorValue, 0xFFA1887F);
      expect(row.kind, CategoryKind.expense);
    });

    test('may keep its own name but not take another\'s', () async {
      final snacks = await categoryId(db, 'Snacks');
      await categories.update(
        snacks,
        name: 'Snacks',
        iconKey: 'cookie',
        colorValue: 0,
      );
      // Names are unique across kinds: an expense can't be called "Salary".
      for (final name in ['', 'Salary', 'Groceries']) {
        await expectLater(
          categories.update(snacks, name: name, iconKey: 'x', colorValue: 0),
          throwsA(isA<ValidationException>()),
          reason: name,
        );
      }
    });

    test('Fees can be renamed; transfers still find it', () async {
      final fees = await categories.getBySystemKey(CategorySystemKey.fees);
      await categories.update(
        fees.id,
        name: 'Bank fees',
        iconKey: fees.iconKey,
        colorValue: fees.colorValue,
      );
      final found = await categories.getBySystemKey(CategorySystemKey.fees);
      expect(found.name, 'Bank fees');
    });
  });

  test('reorder saves a kind\'s new order', () async {
    final income = await categories.watchAll(kind: CategoryKind.income).first;
    await categories.reorder(income.reversed.map((c) => c.id).toList());
    final after = await categories.watchAll(kind: CategoryKind.income).first;
    expect(after.map((c) => c.name), [
      'Other Income',
      'Gift',
      'Interest',
      'Bonus',
      'Salary',
    ]);
  });

  group('archiving', () {
    test('Fees can\'t be archived', () async {
      final fees = await categories.getBySystemKey(CategorySystemKey.fees);
      await expectLater(
        categories.setArchived(fees.id, archived: true),
        throwsA(isA<ValidationException>()),
      );
      expect((await categories.getById(fees.id))!.isArchived, isFalse);
    });

    test('ends the budget from this month; earlier months keep it', () async {
      final clocked = CategoryRepository(
        db,
        clock: () => DateTime(2026, 12, 24),
      );
      final budgets = BudgetRepository(db);
      final snacks = await categoryId(db, 'Snacks');
      await budgets.setBudget(snacks, 150000, from: Month(2026, 10));

      await clocked.setArchived(snacks, archived: true);
      expect(await budgets.amountFor(snacks, Month(2026, 11)), 150000);
      expect(await budgets.amountFor(snacks, Month(2026, 12)), isNull);

      // Restoring doesn't bring the budget back.
      await clocked.setArchived(snacks, archived: false);
      expect(await budgets.amountFor(snacks, Month(2026, 12)), isNull);
    });

    test('a category with no budget adds no budget row', () async {
      await categories.setArchived(
        await categoryId(db, 'Snacks'),
        archived: true,
      );
      expect(await db.select(db.budgets).get(), isEmpty);
    });
  });
}
