import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/formatting/percent.dart';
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

/// How many increases, and how many decreases, the Tracker shows before
/// "Show all".
const comparisonTopCount = 3;

/// Splits [changes] (any order) into the top 3 increases, the top 3
/// decreases, and the rest.
MonthComparison compareMonths(
  ComparisonWindow window,
  Iterable<CategoryChange> changes,
) {
  final sorted = sortChanges(changes);
  final ups = [
    for (final c in sorted)
      if (c.delta > 0) c,
  ];
  // Biggest decrease first: the end of the sorted list, reversed.
  final downs = [
    for (final c in sorted.reversed)
      if (c.delta < 0) c,
  ];
  return MonthComparison(
    window: window,
    ups: ups.take(comparisonTopCount).toList(),
    downs: downs.take(comparisonTopCount).toList(),
    others: [
      ...ups.skip(comparisonTopCount),
      ...downs.skip(comparisonTopCount),
      for (final c in sorted)
        if (c.delta == 0) c,
    ],
    currentTotal: sorted.fold(0, (sum, c) => sum + c.current),
    previousTotal: sorted.fold(0, (sum, c) => sum + c.previous),
  );
}

/// Puts the month's report together from the repository's results.
///
/// [spending] is largest first (as `watchSpendingByCategory` gives it).
/// [now] decides whether the month is in progress: then later days are
/// still to come, and the average counts only the days so far.
TrackerReport buildTrackerReport({
  required Month month,
  required DateTime now,
  required List<CategorySpending> spending,
  required List<DailyTotal> days,
  required MonthComparison comparison,
}) {
  final percents = wholePercents([for (final s in spending) s.amount]);
  final today = month.contains(now) ? now.day : null;
  // Days so far: none for a month still to come, all for a finished one.
  final elapsed = today ?? (now.isBefore(month.start) ? 0 : days.length);
  final spentSoFar = days.take(elapsed).fold(0, (sum, d) => sum + d.amount);
  return TrackerReport(
    month: month,
    categories: [
      for (final (i, s) in spending.indexed)
        CategoryShare(spending: s, percent: percents[i]),
    ],
    days: days,
    today: today,
    averagePerDay: elapsed == 0 ? 0 : (spentSoFar / elapsed).round(),
    comparison: comparison,
  );
}
