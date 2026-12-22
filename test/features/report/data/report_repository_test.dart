import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/report/data/report_repository.dart';
import 'package:trackwize/features/report/domain/report_models.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ReportRepository report;
  late TransactionRepository transactions;
  late int cash;
  late int bank;
  final dec = Month(2026, 12);

  setUp(() async {
    db = openTestDatabase();
    report = ReportRepository(db);
    transactions = TransactionRepository(db);
    cash = await cashAccountId(db);
    bank = await bcaAccountId(db);
  });
  tearDown(() => db.close());

  Future<void> add(String category, int amount, DateTime at) async =>
      transactions.add(
        amount: amount,
        accountId: cash,
        categoryId: await categoryId(db, category),
        occurredAt: at,
      );

  group('summary', () {
    test('an empty month is all zeros', () async {
      final s = await report.watchSummary(dec).first;
      expect((s.income, s.expense, s.net), (0, 0, 0));
    });

    test('counts only this month, edges included', () async {
      await add('Salary', 8000000, DateTime(2026, 12)); // first moment
      await add('Snacks', 20000, DateTime(2026, 12, 31, 23, 59, 59));
      await add('Snacks', 99999, DateTime(2026, 11, 30, 23, 59, 59));
      await add('Snacks', 99999, DateTime(2027));
      final s = await report.watchSummary(dec).first;
      expect((s.income, s.expense, s.net), (8000000, 20000, 7980000));
    });

    test('income only gives a positive net', () async {
      await add('Interest', 1234, DateTime(2026, 12, 31));
      final s = await report.watchSummary(dec).first;
      expect((s.income, s.expense, s.net), (1234, 0, 1234));
    });

    test('transfers are ignored but their fees count as spending', () async {
      await TransferRepository(db).add(
        amount: 1000000,
        fee: 2500,
        fromAccountId: bank,
        toAccountId: cash,
        occurredAt: DateTime(2026, 12, 5),
      );
      final s = await report.watchSummary(dec).first;
      expect((s.income, s.expense), (0, 2500));
      final byCategory = await report.watchSpendingByCategory(dec).first;
      expect(byCategory.single.category.name, 'Fees');
    });
  });

  test('spending by category: largest first, with shares, no income', () async {
    await add('Snacks', 30000, DateTime(2026, 12, 1));
    await add('Food & Drinks', 50000, DateTime(2026, 12, 2));
    await add('Food & Drinks', 20000, DateTime(2026, 12, 3));
    await add('Salary', 5000000, DateTime(2026, 12, 1));
    await add('Groceries', 77777, DateTime(2026, 11, 30)); // other month

    final result = await report.watchSpendingByCategory(dec).first;
    expect(result.map((s) => (s.category.name, s.amount, s.share)), [
      ('Food & Drinks', 70000, 0.7),
      ('Snacks', 30000, 0.3),
    ]);
  });

  test('daily spending covers every day of the month', () async {
    await add('Snacks', 10000, DateTime(2026, 12, 1, 8));
    await add('Snacks', 5000, DateTime(2026, 12, 1, 21));
    await add('Bills', 300000, DateTime(2026, 12, 31, 23, 59));
    await add('Salary', 5000000, DateTime(2026, 12, 1)); // income: excluded

    final days = await report.watchDailySpending(dec).first;
    expect(days, hasLength(31));
    expect(days.first.amount, 15000);
    expect(days[1].amount, 0);
    expect(days.last.amount, 300000);
  });

  test('changes from the previous month: up, down, new and gone', () async {
    // November
    await add('Snacks', 100000, DateTime(2026, 11, 3));
    await add('Transport', 200000, DateTime(2026, 11, 4));
    await add('Entertainment', 50000, DateTime(2026, 11, 5));
    // December
    await add('Snacks', 250000, DateTime(2026, 12, 3));
    await add('Transport', 150000, DateTime(2026, 12, 4));
    await add('Bills', 80000, DateTime(2026, 12, 5));
    // October: too old, ignored
    await add('Groceries', 999999, DateTime(2026, 10, 31));

    // Seen in January: December is over, so whole months are compared.
    final window = ComparisonWindow.of(dec, DateTime(2027, 1, 5));
    final changes = await report.watchChanges(window).first;
    expect(
      changes.map((c) => (c.category.name, c.current, c.previous, c.delta)),
      [
        ('Snacks', 250000, 100000, 150000),
        ('Bills', 80000, 0, 80000),
        ('Transport', 150000, 200000, -50000),
        ('Entertainment', 0, 50000, -50000),
      ],
    );
  });

  test('a month in progress is compared with the same days before', () async {
    // 1–10 November: counted.
    await add('Snacks', 100000, DateTime(2026, 11, 1));
    await add('Snacks', 40000, DateTime(2026, 11, 10, 23, 59));
    // 11 November onwards: after the same days, ignored.
    await add('Snacks', 999999, DateTime(2026, 11, 11));
    await add('Bills', 500000, DateTime(2026, 11, 25));
    // 1–10 December: counted.
    await add('Snacks', 60000, DateTime(2026, 12, 3));
    await add('Transport', 30000, DateTime(2026, 12, 10, 18));
    // Dated later in December (planned ahead): not yet part of it.
    await add('Transport', 777777, DateTime(2026, 12, 11));

    final window = ComparisonWindow.of(dec, DateTime(2026, 12, 10, 9));
    final changes = await report.watchChanges(window).first;
    expect(changes.map((c) => (c.category.name, c.current, c.previous)), [
      ('Transport', 30000, 0),
      ('Snacks', 60000, 140000),
    ]);
  });

  test('the summary updates live when a transaction is added', () async {
    final expectation = expectLater(
      report.watchSummary(dec).map((s) => s.expense),
      emitsInOrder([0, 15000]),
    );
    await pumpEventQueue();
    await add('Snacks', 15000, DateTime(2026, 12, 9));
    await expectation;
  });
}
