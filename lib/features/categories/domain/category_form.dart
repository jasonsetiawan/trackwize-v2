import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/time/month.dart';

// The category screens' wording and rules in plain Dart, so they can be
// unit-tested without a screen.

/// The message under the Name field, or null if the name is fine.
String? validateCategoryName(String name) =>
    name.trim().isEmpty ? 'Enter a name.' : null;

/// Settings' Categories row: "12 expense · 5 income · 7 budgets". Archived
/// categories aren't counted; [budgets] is how many have one this month.
String categoriesSummary(
  Iterable<Category> categories, {
  required int budgets,
}) {
  final active = categories.where((c) => !c.isArchived);
  final expense = active.where((c) => c.kind == CategoryKind.expense).length;
  final income = active.length - expense;
  final parts = [
    '$expense expense',
    '$income income',
    if (budgets > 0) budgets == 1 ? '1 budget' : '$budgets budgets',
  ];
  return parts.join(' · ');
}

/// A row's second line in Settings › Categories.
String categorySubtitle(Category category, {int? budget}) {
  if (category.kind == CategoryKind.income) return 'Income';
  final base = budget == null
      ? 'No budget'
      : 'Budget ${formatRupiah(budget)} a month';
  return category.systemKey == CategorySystemKey.fees
      ? '$base · used by transfer fees'
      : base;
}

/// The help under the budget field. A saved category says from when a
/// change counts ([thisMonth]); a new one just how a budget works.
String budgetHelp({required bool isNew, required Month thisMonth}) => isNew
    ? 'Repeats every month. Leave it blank for no budget.'
    : 'Repeats every month. A change counts from '
          '${formatMonthTitle(thisMonth)}; earlier months keep the budget '
          'they had. Clear it for no budget.';

/// The archive confirmation for [category], which has [entries] entries
/// and a budget of [budget] this month (null for none).
({String title, String body}) categoryArchiveSummary(
  Category category, {
  required int entries,
  int? budget,
}) {
  final leaves = budget == null
      ? 'It leaves the pickers.'
      : 'It leaves the pickers and its ${formatRupiah(budget)} budget stops.';
  final keeps = switch (entries) {
    0 => '',
    1 => ' Its 1 entry keeps it, and past reports still show it.',
    _ => ' Its $entries entries keep it, and past reports still show it.',
  };
  return (
    title: 'Archive ${category.name}?',
    body: '$leaves$keeps You can restore it in Settings › Categories.',
  );
}
