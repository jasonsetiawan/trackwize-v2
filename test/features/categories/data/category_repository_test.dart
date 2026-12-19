import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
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
  });
}
