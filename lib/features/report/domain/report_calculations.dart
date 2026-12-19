import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/report/domain/report_models.dart';

// Pure functions: no database, no widgets. They take plain data in and give
// plain data out, so the tests need no setup.

/// Adds each category's share of the total, keeping the input order.
//
// Flutter: `(Category, int)` is a record, an anonymous tuple like Rust's
// `(Category, i64)` or Python's `tuple`. Fields are read as `.$1`, `.$2`, or
// destructured with a pattern: `for (final (category, amount) in totals)`.
List<CategorySpending> withShares(List<(Category, int)> totals) {
  final total = totals.fold(0, (sum, entry) => sum + entry.$2);
  return [
    for (final (category, amount) in totals)
      CategorySpending(
        category: category,
        amount: amount,
        share: total == 0 ? 0 : amount / total,
      ),
  ];
}

/// One entry per day of [month], including days with nothing spent, so a
/// chart has no gaps. [entries] are (moment, amount) pairs; those outside
/// [month] are ignored.
List<DailyTotal> dailyTotals(Month month, Iterable<(DateTime, int)> entries) {
  // Index 0 is the 1st of the month.
  final amounts = List<int>.filled(month.daysInMonth, 0);
  for (final (moment, amount) in entries) {
    if (month.contains(moment)) {
      amounts[moment.day - 1] += amount;
    }
  }
  return [
    for (var i = 0; i < amounts.length; i++)
      DailyTotal(
        day: DateTime(month.year, month.month, i + 1),
        amount: amounts[i],
      ),
  ];
}

/// Sorts changes for "what went up, what went down": the biggest increase
/// first and the biggest decrease last. Ties go by display order.
List<CategoryChange> sortChanges(Iterable<CategoryChange> changes) {
  return changes.toList()..sort((a, b) {
    final byDelta = b.delta.compareTo(a.delta);
    return byDelta != 0
        ? byDelta
        : a.category.sortOrder.compareTo(b.category.sortOrder);
  });
}
