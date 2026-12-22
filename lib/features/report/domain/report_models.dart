import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';

// Plain, immutable result types for the monthly report. All money is `int`
// rupiah (D3).

/// Question 1: how much came in, went out, and the net.
class MonthlySummary {
  const MonthlySummary({required this.income, required this.expense});

  final int income;

  /// Includes transfer fees. Transfers themselves are never spending.
  final int expense;

  /// Positive when the month saved money, negative when it overspent.
  int get net => income - expense;
}

/// Question 2: one category's share of the month's spending.
class CategorySpending {
  const CategorySpending({
    required this.category,
    required this.amount,
    required this.share,
  });

  final Category category;
  final int amount;

  /// From 0.0 to 1.0. A ratio for display only, never used as money.
  final double share;
}

/// Question 3: spending on one day.
class DailyTotal {
  const DailyTotal({required this.day, required this.amount});

  /// Midnight (local time) at the start of the day.
  final DateTime day;
  final int amount;
}

/// Question 4: one category, this month vs last month.
class CategoryChange {
  const CategoryChange({
    required this.category,
    required this.current,
    required this.previous,
  });

  final Category category;
  final int current;
  final int previous;

  /// Positive: spent more than last month. Negative: spent less.
  int get delta => current - previous;
}

/// What "compared with last month" covers.
///
/// A finished (or future) month is compared with the whole month before. A
/// month in progress is compared with the same days of the month before:
/// on 22 December, 1–22 December against 1–22 November. Otherwise early in
/// a month nearly everything would look "down".
class ComparisonWindow {
  const ComparisonWindow._({
    required this.month,
    required this.currentEnd,
    required this.previousEnd,
    required this.sameDays,
  });

  /// The window for [month], seen on [now].
  factory ComparisonWindow.of(Month month, DateTime now) {
    final previous = month.previous;
    if (!month.contains(now)) {
      return ComparisonWindow._(
        month: month,
        currentEnd: month.end,
        previousEnd: previous.end,
        sameDays: null,
      );
    }
    // Days 1 to today. Built from the calendar date, not by adding hours, so
    // a daylight-saving change can't shift it.
    final days = now.day;
    return ComparisonWindow._(
      month: month,
      currentEnd: DateTime(month.year, month.month, days + 1),
      // On 31 March, February has fewer days: then it's all of February.
      previousEnd: days < previous.daysInMonth
          ? DateTime(previous.year, previous.month, days + 1)
          : previous.end,
      sameDays: days < previous.daysInMonth ? days : null,
    );
  }

  final Month month;

  /// This month's part: [month]'s start to here (exclusive).
  final DateTime currentEnd;

  /// The previous month's part: its start to here (exclusive).
  final DateTime previousEnd;

  /// How many days of each month are compared, or null when it's the whole
  /// previous month.
  final int? sameDays;

  DateTime get currentStart => month.start;
  DateTime get previousStart => month.previous.start;
}

/// One category's spending with its whole-number percent of the month's
/// spending. The percents of a month add up to 100 (largest remainder).
class CategoryShare {
  const CategoryShare({required this.spending, required this.percent});

  final CategorySpending spending;
  final int percent;

  Category get category => spending.category;
  int get amount => spending.amount;
}

/// Question 4 for the Tracker: the categories that went up and down most,
/// and the totals being compared.
class MonthComparison {
  const MonthComparison({
    required this.window,
    required this.ups,
    required this.downs,
    required this.others,
    required this.currentTotal,
    required this.previousTotal,
  });

  final ComparisonWindow window;

  /// The biggest increases (at most 3), biggest first.
  final List<CategoryChange> ups;

  /// The biggest decreases (at most 3), biggest first.
  final List<CategoryChange> downs;

  /// Everything else, for "Show all": smaller changes and no change.
  final List<CategoryChange> others;

  final int currentTotal;
  final int previousTotal;

  int get categoryCount => ups.length + downs.length + others.length;

  /// The change in total spending, as a whole percent (+12 means 12% more),
  /// or null when nothing was spent before, so there's nothing to compare.
  int? get percentChange => previousTotal == 0
      ? null
      : ((currentTotal - previousTotal) * 100 / previousTotal).round();
}

/// Everything the Tracker tab shows for one month, apart from the totals
/// card (which it shares with Transactions).
class TrackerReport {
  const TrackerReport({
    required this.month,
    required this.categories,
    required this.days,
    required this.today,
    required this.averagePerDay,
    required this.comparison,
  });

  /// How many categories the donut and the list show before "N more".
  static const topCount = 5;

  final Month month;

  /// Every category with spending, largest first.
  final List<CategoryShare> categories;

  /// Every day of the month, zeros included.
  final List<DailyTotal> days;

  /// Today's day number while [month] is in progress (later days are
  /// still to come), else null.
  final int? today;

  /// The month's spending divided by the days so far (the whole month once
  /// it's over). Whole rupiah, rounded.
  final int averagePerDay;

  final MonthComparison comparison;

  /// Nothing spent this month: the Tracker shows its empty card.
  bool get isEmpty => categories.isEmpty;

  /// The month's spending: the donut's centre.
  int get totalSpent => categories.fold(0, (sum, c) => sum + c.amount);

  List<CategoryShare> get top => categories.take(topCount).toList();

  /// The categories after the top 5: the donut's grey slice.
  List<CategoryShare> get rest => categories.skip(topCount).toList();

  int get restAmount => rest.fold(0, (sum, c) => sum + c.amount);

  /// The sum of [rest]'s percents, so the slice and its rows agree.
  int get restPercent => rest.fold(0, (sum, c) => sum + c.percent);
}
