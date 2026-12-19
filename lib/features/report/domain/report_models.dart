import 'package:trackwize/core/db/app_database.dart';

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
