import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/report/domain/report_models.dart';

// Plain Dart: how a month's spending stands against its budgets. All money
// is `int` rupiah (D3); fractions are for drawing bars only.

/// One budgeted category in one month.
class BudgetLine {
  const BudgetLine({
    required this.category,
    required this.budget,
    required this.spent,
  });

  final Category category;

  /// The month's budget, always above 0.
  final int budget;
  final int spent;

  /// What's left; negative once over budget.
  int get left => budget - spent;

  bool get isOver => spent > budget;

  /// Spent as a share of the budget: 0.5 is half used, 1.5 is 50% over.
  double get used => spent / budget;
}

/// The Tracker's Budgets card for one month.
class BudgetReport {
  const BudgetReport({
    required this.month,
    required this.lines,
    required this.pace,
  });

  final Month month;

  /// Over budget first, then the most used, so the ones to watch are on top.
  final List<BudgetLine> lines;

  /// How far through [month] today is (0 to 1), for the "today" tick, or
  /// null when the month isn't in progress.
  final double? pace;

  /// No category has a budget this month: the card offers to set one.
  bool get isEmpty => lines.isEmpty;

  int get totalBudget => lines.fold(0, (sum, l) => sum + l.budget);
  int get totalSpent => lines.fold(0, (sum, l) => sum + l.spent);
  int get totalLeft => totalBudget - totalSpent;
  bool get isOver => totalSpent > totalBudget;
}

/// How far through [month] the end of today is: on 22 December, 22/31. Null
/// for a month that's over or still to come.
double? monthPace(Month month, DateTime now) =>
    month.contains(now) ? now.day / month.daysInMonth : null;

/// Joins [budgets] (each budgeted category and its amount for [month]) with
/// the month's [spending], and sorts the lines.
BudgetReport buildBudgetReport({
  required Month month,
  required DateTime now,
  required List<(Category, int)> budgets,
  required List<CategorySpending> spending,
}) {
  final spentBy = {for (final s in spending) s.category.id: s.amount};
  final lines = [
    for (final (category, budget) in budgets)
      BudgetLine(
        category: category,
        budget: budget,
        spent: spentBy[category.id] ?? 0,
      ),
  ];
  lines.sort((a, b) {
    // a.spent / a.budget against b.spent / b.budget, cross-multiplied so it
    // stays in whole numbers. Ties keep the categories' own order.
    final byUse = (b.spent * a.budget).compareTo(a.spent * b.budget);
    return byUse != 0
        ? byUse
        : a.category.sortOrder.compareTo(b.category.sortOrder);
  });
  return BudgetReport(month: month, lines: lines, pace: monthPace(month, now));
}
