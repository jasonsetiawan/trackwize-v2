import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/report/domain/report_calculations.dart';
import 'package:trackwize/features/report/domain/report_models.dart';

Category _category(int id, String name, {int sortOrder = 0}) => Category(
  id: id,
  name: name,
  kind: CategoryKind.expense,
  iconKey: 'x',
  colorValue: 0,
  sortOrder: sortOrder,
  isArchived: false,
  createdAt: DateTime(2026),
);

void main() {
  group('withShares', () {
    test('shares add up to 1', () {
      final result = withShares([
        (_category(1, 'Food'), 750),
        (_category(2, 'Snacks'), 250),
      ]);
      expect(result.map((s) => s.share), [0.75, 0.25]);
    });

    test('empty input gives an empty list', () {
      expect(withShares([]), isEmpty);
    });
  });

  group('dailyTotals', () {
    test('one entry per day, zeros included, summed per day', () {
      final month = Month(2026, 2);
      final result = dailyTotals(month, [
        (DateTime(2026, 2), 1000),
        (DateTime(2026, 2, 1, 23, 59), 500),
        (DateTime(2026, 2, 28, 12), 300),
        (DateTime(2026, 3), 9999), // next month: ignored
      ]);
      expect(result, hasLength(28));
      expect(result.first.day, DateTime(2026, 2));
      expect(result.first.amount, 1500);
      expect(result[1].amount, 0);
      expect(result.last.day, DateTime(2026, 2, 28));
      expect(result.last.amount, 300);
    });
  });

  group('sortChanges', () {
    test('biggest increase first, biggest decrease last', () {
      final food = _category(1, 'Food', sortOrder: 0);
      final snacks = _category(2, 'Snacks', sortOrder: 1);
      final bills = _category(3, 'Bills', sortOrder: 2);
      final result = sortChanges([
        CategoryChange(category: food, current: 100, previous: 300),
        CategoryChange(category: snacks, current: 500, previous: 100),
        CategoryChange(category: bills, current: 200, previous: 200),
      ]);
      expect(result.map((c) => c.category.name), ['Snacks', 'Bills', 'Food']);
      expect(result.map((c) => c.delta), [400, 0, -200]);
    });
  });
}
