import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/budgets/domain/budget_report.dart';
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

CategorySpending _spent(Category c, int amount) =>
    CategorySpending(category: c, amount: amount, share: 0);

void main() {
  final dec = Month(2026, 12);
  final fun = _category(1, 'Entertainment', sortOrder: 6);
  final bills = _category(2, 'Bills', sortOrder: 5);
  final food = _category(3, 'Food & Drinks');
  final housing = _category(4, 'Housing', sortOrder: 4);

  group('BudgetLine', () {
    test('under budget', () {
      final line = BudgetLine(category: bills, budget: 300000, spent: 250000);
      expect(line.left, 50000);
      expect(line.isOver, isFalse);
      expect(line.used, closeTo(0.833, 0.001));
    });

    test('exactly at the budget is not over', () {
      final line = BudgetLine(category: bills, budget: 300000, spent: 300000);
      expect(line.left, 0);
      expect(line.isOver, isFalse);
    });

    test('over budget', () {
      final line = BudgetLine(category: fun, budget: 100000, spent: 150000);
      expect(line.left, -50000);
      expect(line.isOver, isTrue);
      expect(line.used, 1.5);
    });
  });

  group('monthPace', () {
    test('a month in progress: the end of today', () {
      expect(monthPace(dec, DateTime(2026, 12, 22, 8)), 22 / 31);
      expect(monthPace(dec, DateTime(2026, 12, 31, 23)), 1);
    });

    test('a finished or future month has none', () {
      expect(monthPace(dec, DateTime(2027, 1, 1)), isNull);
      expect(monthPace(dec, DateTime(2026, 11, 30)), isNull);
    });
  });

  group('buildBudgetReport', () {
    test('only budgeted categories, with what each spent', () {
      final report = buildBudgetReport(
        month: dec,
        now: DateTime(2026, 12, 22),
        budgets: [(bills, 300000), (food, 1000000)],
        // Housing has spending but no budget: it's left out.
        spending: [_spent(housing, 1750000), _spent(bills, 250000)],
      );
      expect(report.lines.map((l) => (l.category.name, l.spent)), [
        ('Bills', 250000),
        ('Food & Drinks', 0),
      ]);
      expect(report.pace, 22 / 31);
    });

    test('sorts over budget first, then the most used', () {
      final report = buildBudgetReport(
        month: dec,
        now: DateTime(2027, 2),
        budgets: [(food, 1000000), (bills, 300000), (fun, 100000)],
        spending: [
          _spent(food, 25000),
          _spent(bills, 250000),
          _spent(fun, 150000),
        ],
      );
      expect(report.lines.map((l) => l.category.name), [
        'Entertainment',
        'Bills',
        'Food & Drinks',
      ]);
      expect(report.pace, isNull);
    });

    test('ties keep the categories\' order', () {
      final report = buildBudgetReport(
        month: dec,
        now: DateTime(2027, 2),
        budgets: [(fun, 100000), (bills, 100000)],
        spending: const [],
      );
      expect(report.lines.map((l) => l.category.name), [
        'Bills',
        'Entertainment',
      ]);
    });

    test('totals add up, and say when the whole is over', () {
      final report = buildBudgetReport(
        month: dec,
        now: DateTime(2027, 2),
        budgets: [(bills, 300000), (fun, 100000)],
        spending: [_spent(bills, 300000), _spent(fun, 150000)],
      );
      expect(report.totalBudget, 400000);
      expect(report.totalSpent, 450000);
      expect(report.totalLeft, -50000);
      expect(report.isOver, isTrue);
    });

    test('no budgets: an empty report', () {
      final report = buildBudgetReport(
        month: dec,
        now: DateTime(2026, 12, 1),
        budgets: const [],
        spending: [_spent(bills, 1000)],
      );
      expect(report.isEmpty, isTrue);
      expect(report.totalBudget, 0);
    });
  });

  test('Month.key is YYYYMM and round-trips', () {
    expect(dec.key, 202612);
    expect(Month(2027, 1).key, greaterThan(dec.key));
    expect(Month.fromKey(202612), dec);
  });
}
