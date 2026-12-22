import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/report/domain/report_calculations.dart';
import 'package:trackwize/features/report/domain/report_models.dart';

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(ref.watch(appDatabaseProvider)),
);

/// The monthly report's queries. Each one is a live `Stream`, so the report
/// refreshes as soon as a transaction is added, edited or deleted.
///
/// Only the `transactions` table is read. Transfers move money between the
/// user's own accounts and are never income or spending; a transfer's fee
/// is already a transaction (category Fees), so it is counted.
class ReportRepository {
  ReportRepository(this._db);

  final AppDatabase _db;

  $TransactionsTable get _t => _db.transactions;

  Expression<bool> _inRange(DateTime start, DateTime end) =>
      _t.occurredAt.isBiggerOrEqualValue(start) &
      _t.occurredAt.isSmallerThanValue(end);

  Expression<bool> get _isExpense => _t.kind.equalsValue(CategoryKind.expense);

  /// Income, spending and net for [month].
  Stream<MonthlySummary> watchSummary(Month month) {
    // Flutter (drift): `selectOnly` + aggregate expressions is the Dart form
    // of `SELECT SUM(amount) FILTER (WHERE kind = 'income'), ... FROM ...`.
    // A SUM over no rows is NULL in SQL, hence the `?? 0`.
    final income = _t.amount.sum(
      filter: _t.kind.equalsValue(CategoryKind.income),
    );
    final expense = _t.amount.sum(filter: _isExpense);
    final query = _db.selectOnly(_t)
      ..addColumns([income, expense])
      ..where(_inRange(month.start, month.end));
    return query.watchSingle().map(
      (row) => MonthlySummary(
        income: row.read(income) ?? 0,
        expense: row.read(expense) ?? 0,
      ),
    );
  }

  /// Spending per category for [month], largest first. Categories with no
  /// spending are left out.
  Stream<List<CategorySpending>> watchSpendingByCategory(Month month) {
    final c = _db.categories;
    final total = _t.amount.sum();
    // SELECT categories.*, SUM(t.amount) FROM categories
    // JOIN transactions t ON t.category_id = categories.id
    // WHERE <expense in month> GROUP BY categories.id ORDER BY 2 DESC
    final query =
        _db.select(c).join([
            innerJoin(_t, _t.categoryId.equalsExp(c.id), useColumns: false),
          ])
          ..addColumns([total])
          ..where(_isExpense & _inRange(month.start, month.end))
          ..groupBy([c.id])
          ..orderBy([OrderingTerm.desc(total), OrderingTerm.asc(c.sortOrder)]);
    return query.watch().map(
      (rows) => withShares([
        for (final row in rows) (row.readTable(c), row.read(total) ?? 0),
      ]),
    );
  }

  /// Spending on every day of [month], zeros included.
  Stream<List<DailyTotal>> watchDailySpending(Month month) {
    // Grouping by day happens in Dart, not SQL: dates are stored as UTC
    // seconds, and Dart's `DateTime` already knows the phone's time zone.
    // A month is at most a few hundred rows, so this is cheap.
    final query = _db.selectOnly(_t)
      ..addColumns([_t.occurredAt, _t.amount])
      ..where(_isExpense & _inRange(month.start, month.end));
    return query.watch().map(
      (rows) => dailyTotals(month, [
        for (final row in rows)
          (row.read(_t.occurredAt)!, row.read(_t.amount)!),
      ]),
    );
  }

  /// Spending per category in this month's part of [window] compared with
  /// the previous month's part, biggest increase first. A category appears
  /// if it had spending in either part.
  ///
  /// For a finished month that's the whole month against the whole month
  /// before; for a month in progress, the same days of each (see
  /// [ComparisonWindow]).
  Stream<List<CategoryChange>> watchChanges(ComparisonWindow window) {
    final c = _db.categories;
    // The previous part always ends before this month starts, so one
    // filter on the month's start tells the two parts apart.
    final current = _t.amount.sum(
      filter: _t.occurredAt.isBiggerOrEqualValue(window.currentStart),
    );
    final before = _t.amount.sum(
      filter: _t.occurredAt.isSmallerThanValue(window.currentStart),
    );
    final query =
        _db.select(c).join([
            innerJoin(_t, _t.categoryId.equalsExp(c.id), useColumns: false),
          ])
          ..addColumns([current, before])
          ..where(
            _isExpense &
                (_inRange(window.previousStart, window.previousEnd) |
                    _inRange(window.currentStart, window.currentEnd)),
          )
          ..groupBy([c.id]);
    return query.watch().map(
      (rows) => sortChanges([
        for (final row in rows)
          CategoryChange(
            category: row.readTable(c),
            current: row.read(current) ?? 0,
            previous: row.read(before) ?? 0,
          ),
      ]),
    );
  }
}
