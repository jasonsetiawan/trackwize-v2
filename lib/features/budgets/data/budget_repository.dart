import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/month.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepository(ref.watch(appDatabaseProvider)),
);

/// Reads and writes monthly budgets for expense categories.
///
/// A budget repeats every month. Each change is a row starting in the month
/// it was made, so a month's budget is the category's latest row starting
/// on or before that month, and earlier months keep theirs. A row without
/// an amount means "no budget from here on".
class BudgetRepository {
  BudgetRepository(this._db);

  final AppDatabase _db;

  // Flutter (drift): some queries are clearer as SQL than as Dart builders.
  // `customSelect` runs raw SQL with `?` parameters (never string-pasted
  // values, so no SQL injection), and `readsFrom` names the tables it reads,
  // so `.watch()` knows when to run it again.
  //
  // The subquery picks, for each category, the latest row starting on or
  // before the month: SQL's way of saying "the amount in force then".
  static const _inForce = '''
SELECT c.*, b.amount AS budget_amount
FROM budgets b
JOIN categories c ON c.id = b.category_id
WHERE b.from_month = (
  SELECT MAX(b2.from_month) FROM budgets b2
  WHERE b2.category_id = b.category_id AND b2.from_month <= ?
)
''';

  /// Every category with a budget in [month], with that budget, in the
  /// categories' order. Updated live.
  Stream<List<(Category, int)>> watchMonth(Month month) => _db
      .customSelect(
        '$_inForce AND b.amount IS NOT NULL ORDER BY c.sort_order, c.id',
        variables: [Variable.withInt(month.key)],
        readsFrom: {_db.budgets, _db.categories},
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            (_db.categories.map(row.data), row.read<int>('budget_amount')),
        ],
      );

  /// Each category's budget in [month], by category id, updated live. Only
  /// categories with a budget appear.
  Stream<Map<int, int>> watchAmounts(Month month) => watchMonth(
    month,
  ).map((rows) => {for (final (c, amount) in rows) c.id: amount});

  /// Category [categoryId]'s budget in [month], or null for none.
  Future<int?> amountFor(int categoryId, Month month) async {
    final row = await _db
        .customSelect(
          '$_inForce AND b.category_id = ?',
          variables: [
            Variable.withInt(month.key),
            Variable.withInt(categoryId),
          ],
          readsFrom: {_db.budgets, _db.categories},
        )
        .getSingleOrNull();
    return row?.readNullable<int>('budget_amount');
  }

  /// Sets category [categoryId]'s budget to [amount] (null for none) from
  /// [from] on. Months before [from] keep what they had.
  ///
  /// Only expense categories have budgets, and an amount must be above 0.
  Future<void> setBudget(
    int categoryId,
    int? amount, {
    required Month from,
  }) => _db.transaction(() async {
    if (amount != null && amount <= 0) {
      throw const ValidationException('A budget must be more than Rp 0.');
    }
    final category = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(categoryId))).getSingleOrNull();
    if (category == null) {
      throw ValidationException('Category $categoryId no longer exists.');
    }
    if (category.kind != CategoryKind.expense && amount != null) {
      throw const ValidationException('Only expense categories have budgets.');
    }
    // Nothing changes: don't add a row that repeats the one in force.
    if (await amountFor(categoryId, from) == amount) return;

    // Flutter (drift): an "upsert". The unique key (category, month) means a
    // second change in the same month replaces the first instead of adding
    // another row.
    await _db
        .into(_db.budgets)
        .insert(
          BudgetsCompanion.insert(
            categoryId: categoryId,
            fromMonth: from.key,
            amount: Value(amount),
          ),
          onConflict: DoUpdate(
            (_) => BudgetsCompanion(amount: Value(amount)),
            target: [_db.budgets.categoryId, _db.budgets.fromMonth],
          ),
        );
  });
}
