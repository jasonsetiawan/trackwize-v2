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

  group('ComparisonWindow', () {
    final dec = Month(2026, 12);

    test('a finished month is compared with the whole month before', () {
      final w = ComparisonWindow.of(dec, DateTime(2027, 1, 3));
      expect(w.sameDays, isNull);
      expect(
        (w.currentStart, w.currentEnd),
        (DateTime(2026, 12), DateTime(2027)),
      );
      expect(
        (w.previousStart, w.previousEnd),
        (DateTime(2026, 11), DateTime(2026, 12)),
      );
    });

    test('a month in progress is compared day for day', () {
      final w = ComparisonWindow.of(dec, DateTime(2026, 12, 22, 23, 30));
      expect(w.sameDays, 22);
      expect(w.currentEnd, DateTime(2026, 12, 23));
      expect(w.previousEnd, DateTime(2026, 11, 23));
    });

    test('a shorter month before is compared whole', () {
      // 31 March: February has only 28 days.
      final w = ComparisonWindow.of(Month(2027, 3), DateTime(2027, 3, 31, 8));
      expect(w.sameDays, isNull);
      expect(w.previousEnd, DateTime(2027, 3));
      // 28 March: 1–28 February is all of it too.
      final w28 = ComparisonWindow.of(Month(2027, 3), DateTime(2027, 3, 28));
      expect(w28.sameDays, isNull);
      // 27 March: 1–27 February.
      final w27 = ComparisonWindow.of(Month(2027, 3), DateTime(2027, 3, 27));
      expect((w27.sameDays, w27.previousEnd), (27, DateTime(2027, 2, 28)));
    });

    test('a future month is compared whole', () {
      final w = ComparisonWindow.of(Month(2027, 2), DateTime(2026, 12, 22));
      expect(w.sameDays, isNull);
    });
  });

  group('compareMonths', () {
    final window = ComparisonWindow.of(Month(2026, 11), DateTime(2026, 12, 5));
    CategoryChange change(int id, int current, int previous) => CategoryChange(
      category: _category(id, 'C$id', sortOrder: id),
      current: current,
      previous: previous,
    );

    test('top 3 up and down, biggest first; the rest for Show all', () {
      final result = compareMonths(window, [
        change(1, 500, 100), // +400
        change(2, 300, 250), // +50
        change(3, 900, 600), // +300
        change(4, 120, 100), // +20, 4th increase
        change(5, 0, 80), // -80
        change(6, 100, 400), // -300
        change(7, 50, 60), // -10
        change(8, 10, 30), // -20, the 3rd biggest decrease
        change(9, 75, 75), // no change
      ]);
      expect(result.ups.map((c) => c.delta), [400, 300, 50]);
      expect(result.downs.map((c) => c.delta), [-300, -80, -20]);
      expect(result.others.map((c) => c.delta), [20, -10, 0]);
      expect(result.categoryCount, 9);
      expect(result.currentTotal, 2055);
      expect(result.previousTotal, 1695);
      // 2055 / 1695 = +21.2%
      expect(result.percentChange, 21);
    });

    test('nothing spent before: no percent', () {
      final result = compareMonths(window, [change(1, 500, 0)]);
      expect(result.percentChange, isNull);
      expect(result.downs, isEmpty);
    });

    test('spending less gives a negative percent', () {
      final result = compareMonths(window, [change(1, 2964500, 4055000)]);
      expect(result.percentChange, -27);
    });
  });

  group('buildTrackerReport', () {
    final nov = Month(2026, 11);
    CategorySpending spent(int id, int amount) => CategorySpending(
      category: _category(id, 'C$id'),
      amount: amount,
      share: 0,
    );
    List<DailyTotal> days(Month month, Map<int, int> amounts) => [
      for (var d = 1; d <= month.daysInMonth; d++)
        DailyTotal(
          day: DateTime(month.year, month.month, d),
          amount: amounts[d] ?? 0,
        ),
    ];
    final noChanges = compareMonths(
      ComparisonWindow.of(nov, DateTime(2027)),
      [],
    );

    test('percents add to 100; top 5 and the rest', () {
      // The mockup's November: 4.850.000 over 7 categories.
      final report = buildTrackerReport(
        month: nov,
        now: DateTime(2026, 12, 22),
        spending: [
          spent(1, 1750000),
          spent(2, 1240000),
          spent(3, 620000),
          spent(4, 480000),
          spent(5, 410000),
          spent(6, 230000),
          spent(7, 120000),
        ],
        days: days(nov, {1: 4850000}),
        comparison: noChanges,
      );
      expect(report.categories.map((c) => c.percent), [
        36,
        26,
        13,
        10,
        8,
        5,
        2,
      ]);
      expect(report.top, hasLength(5));
      expect(report.rest.map((c) => c.amount), [230000, 120000]);
      expect((report.restAmount, report.restPercent), (350000, 7));
      expect(report.isEmpty, isFalse);
    });

    test('a finished month: no today, average over every day', () {
      final report = buildTrackerReport(
        month: nov,
        now: DateTime(2026, 12, 22),
        spending: [spent(1, 4850000)],
        days: days(nov, {1: 4850000}),
        comparison: noChanges,
      );
      expect(report.today, isNull);
      // 4.850.000 / 30, rounded.
      expect(report.averagePerDay, 161667);
    });

    test('a month in progress: average over the days so far', () {
      final dec = Month(2026, 12);
      final report = buildTrackerReport(
        month: dec,
        now: DateTime(2026, 12, 22, 8),
        spending: [spent(1, 2964500)],
        // A bill planned for the 28th isn't spent yet.
        days: days(dec, {1: 2964500, 28: 500000}),
        comparison: noChanges,
      );
      expect(report.today, 22);
      expect(report.averagePerDay, 134750);
    });

    test('a month with no spending is empty', () {
      final report = buildTrackerReport(
        month: Month(2027, 1),
        now: DateTime(2026, 12, 22),
        spending: const [],
        days: days(Month(2027, 1), const {}),
        comparison: noChanges,
      );
      expect(report.isEmpty, isTrue);
      expect(report.averagePerDay, 0);
      expect(report.rest, isEmpty);
    });
  });
}
