import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/seed_data.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/categories/domain/category_form.dart';
import 'package:trackwize/features/categories/domain/category_style.dart';

Category _category(
  String name, {
  CategoryKind kind = CategoryKind.expense,
  bool archived = false,
  String? systemKey,
}) => Category(
  id: name.hashCode,
  name: name,
  kind: kind,
  iconKey: 'x',
  colorValue: 0,
  sortOrder: 0,
  isArchived: archived,
  systemKey: systemKey,
  createdAt: DateTime(2026),
);

void main() {
  test('a name is required', () {
    expect(validateCategoryName('  '), 'Enter a name.');
    expect(validateCategoryName('Coffee'), isNull);
  });

  group('categoriesSummary', () {
    final list = [
      _category('Snacks'),
      _category('Groceries'),
      _category('Pets', archived: true),
      _category('Salary', kind: CategoryKind.income),
    ];

    test('counts active ones by kind, and budgets', () {
      expect(
        categoriesSummary(list, budgets: 2),
        '2 expense · 1 income · 2 budgets',
      );
      expect(
        categoriesSummary(list, budgets: 1),
        '2 expense · 1 income · 1 budget',
      );
    });

    test('leaves budgets out when there are none', () {
      expect(categoriesSummary(list, budgets: 0), '2 expense · 1 income');
    });
  });

  test('categorySubtitle: budget, none, Fees, income', () {
    expect(
      categorySubtitle(_category('Snacks'), budget: 150000),
      'Budget Rp 150.000 a month',
    );
    expect(categorySubtitle(_category('Housing')), 'No budget');
    expect(
      categorySubtitle(_category('Fees', systemKey: CategorySystemKey.fees)),
      'No budget · used by transfer fees',
    );
    expect(
      categorySubtitle(_category('Salary', kind: CategoryKind.income)),
      'Income',
    );
  });

  test('budgetHelp says from when a change counts', () {
    expect(
      budgetHelp(isNew: true, thisMonth: Month(2026, 12)),
      'Repeats every month. Leave it blank for no budget.',
    );
    expect(
      budgetHelp(isNew: false, thisMonth: Month(2026, 12)),
      contains('A change counts from December 2026; earlier months keep'),
    );
  });

  group('categoryArchiveSummary', () {
    test('with a budget and entries', () {
      final s = categoryArchiveSummary(
        _category('Snacks'),
        entries: 42,
        budget: 150000,
      );
      expect(s.title, 'Archive Snacks?');
      expect(
        s.body,
        'It leaves the pickers and its Rp 150.000 budget stops. Its 42 '
        'entries keep it, and past reports still show it. You can restore it '
        'in Settings › Categories.',
      );
    });

    test('with no budget and one entry, or none', () {
      expect(
        categoryArchiveSummary(_category('Pets'), entries: 1).body,
        startsWith('It leaves the pickers. Its 1 entry keeps it'),
      );
      expect(
        categoryArchiveSummary(_category('Pets'), entries: 0).body,
        'It leaves the pickers. You can restore it in Settings › Categories.',
      );
    });
  });

  group('the form\'s choices', () {
    test('24 icons and 20 colours, each with its own name', () {
      expect(categoryIcons, hasLength(24));
      expect(categoryColors, hasLength(20));
      expect(categoryIcons.map((i) => i.name).toSet(), hasLength(24));
      expect(categoryColors.map((c) => c.name).toSet(), hasLength(20));
      expect(categoryColors.map((c) => c.value).toSet(), hasLength(20));
    });

    test('every icon is drawn', () {
      for (final icon in categoryIcons) {
        expect(hasIcon(icon.key), isTrue, reason: icon.key);
      }
    });

    test('every seeded category\'s icon and colour can be picked', () {
      final icons = {for (final i in categoryIcons) i.key};
      final colors = {for (final c in categoryColors) c.value};
      for (final seeded in defaultCategories) {
        expect(icons, contains(seeded.iconKey.value), reason: '${seeded.name}');
        expect(
          colors,
          contains(seeded.colorValue.value),
          reason: '${seeded.name}',
        );
      }
    });
  });
}
