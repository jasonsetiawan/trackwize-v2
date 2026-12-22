import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/transactions/domain/month_entries.dart';

// Plain unit tests: the rows are built by hand, no database involved.

final _created = DateTime(2026, 12);

Account account(int id, String name) => Account(
  id: id,
  name: name,
  type: AccountType.cash,
  openingBalance: 0,
  sortOrder: id,
  isArchived: false,
  createdAt: _created,
  iconKey: 'account_balance_wallet',
  colorValue: 0xFF2E7D32,
);

Category category(int id, String name, CategoryKind kind) => Category(
  id: id,
  name: name,
  kind: kind,
  iconKey: 'more_horiz',
  colorValue: 0xFFBDBDBD,
  sortOrder: id,
  isArchived: false,
  createdAt: _created,
);

Transaction tx(
  int id,
  int amount,
  CategoryKind kind,
  DateTime at, {
  int categoryId = 1,
  int accountId = 1,
}) => Transaction(
  id: id,
  amount: amount,
  kind: kind,
  accountId: accountId,
  categoryId: categoryId,
  occurredAt: at,
  source: TransactionSource.manual,
  createdAt: _created,
  updatedAt: _created,
);

Transfer transfer(int id, int amount, DateTime at, {int fee = 0, int? feeId}) =>
    Transfer(
      id: id,
      amount: amount,
      fee: fee,
      fromAccountId: 2,
      toAccountId: 1,
      feeTransactionId: feeId,
      occurredAt: at,
      createdAt: _created,
      updatedAt: _created,
    );

void main() {
  const expense = CategoryKind.expense;
  const income = CategoryKind.income;
  final accounts = {1: account(1, 'Cash'), 2: account(2, 'BCA')};
  final categories = {
    1: category(1, 'Snacks', expense),
    2: category(2, 'Salary', income),
    11: category(11, 'Fees', expense),
  };

  List<Entry> build(List<Transaction> t, List<Transfer> tr) => buildEntries(
    transactions: t,
    transfers: tr,
    categories: categories,
    accounts: accounts,
  );

  group('buildEntries', () {
    test('hides a transfer\'s fee expense; the transfer row carries it', () {
      final at = DateTime(2026, 12, 19, 10);
      final entries = build(
        [tx(7, 2500, expense, at, categoryId: 11, accountId: 2)],
        [transfer(3, 500000, at, fee: 2500, feeId: 7)],
      );
      expect(entries, hasLength(1));
      final row = entries.single as TransferEntry;
      expect((row.from.name, row.to.name), ('BCA', 'Cash'));
      expect(row.transfer.fee, 2500);
    });

    test('keeps ordinary expenses in the Fees category', () {
      final at = DateTime(2026, 12, 19);
      final entries = build([tx(8, 6500, expense, at, categoryId: 11)], []);
      expect(entries.single, isA<TransactionEntry>());
    });

    test('skips an entry whose category or account is not loaded yet', () {
      final at = DateTime(2026, 12, 19);
      final entries = build([
        tx(1, 1000, expense, at, categoryId: 99),
        tx(2, 1000, expense, at, accountId: 99),
        tx(3, 1000, expense, at),
      ], []);
      expect(entries.map((e) => e.id), [3]);
    });
  });

  group('groupByDay', () {
    test('newest day first, newest entry first within a day', () {
      final groups = groupByDay(
        build([
          tx(1, 25000, expense, DateTime(2026, 12, 18, 9)),
          tx(2, 18000, expense, DateTime(2026, 12, 20, 8)),
          tx(3, 62000, expense, DateTime(2026, 12, 20, 19)),
          // Same moment as id 3: the higher id (added later) goes first.
          tx(4, 1000, expense, DateTime(2026, 12, 20, 19)),
        ], []),
      );
      expect(groups.map((g) => g.day), [
        DateTime(2026, 12, 20),
        DateTime(2026, 12, 18),
      ]);
      expect(groups.first.entries.map((e) => e.id), [4, 3, 2]);
    });

    test('23:59 and 00:00 fall on different days', () {
      final groups = groupByDay(
        build([
          tx(1, 1000, expense, DateTime(2026, 12, 19, 23, 59)),
          tx(2, 1000, expense, DateTime(2026, 12, 20)),
        ], []),
      );
      expect(groups, hasLength(2));
    });

    test('a day\'s total: income minus spending, fees in, transfers out', () {
      final at = DateTime(2026, 12, 19, 12);
      final groups = groupByDay(
        build(
          [
            tx(1, 150000, expense, at),
            tx(2, 50000, income, at, categoryId: 2),
            tx(7, 2500, expense, at, categoryId: 11, accountId: 2),
          ],
          [transfer(3, 500000, at, fee: 2500, feeId: 7)],
        ),
      );
      // -150.000 + 50.000 - 2.500 (fee); the 500.000 moved is not counted.
      expect(groups.single.total, -102500);
    });

    test('no entries, no days', () {
      expect(groupByDay([]), isEmpty);
    });
  });

  group('deleteManySummary', () {
    final at = DateTime(2026, 12, 20, 12);
    TransactionEntry spent(int id, int amount, {String? note}) =>
        TransactionEntry(
          transaction: tx(id, amount, expense, at).copyWith(note: Value(note)),
          category: categories[1]!,
          account: accounts[1]!,
        );
    TransferEntry moved(int id, int amount, {int fee = 0}) => TransferEntry(
      transfer: transfer(id, amount, at, fee: fee),
      from: accounts[2]!,
      to: accounts[1]!,
    );

    test('rows are named by description, else category, else accounts', () {
      expect(spent(1, 1, note: 'Lunch').title, 'Lunch');
      expect(spent(2, 1).title, 'Snacks');
      expect(moved(1, 1).title, 'BCA → Cash');
    });

    test('one entry', () {
      final s = deleteManySummary([spent(1, 25000, note: 'Lunch')]);
      expect(s.title, 'Delete 1 entry?');
      expect(s.body, "Lunch, Rp 25.000. This can't be undone.");
    });

    test('two entries are both named, with their total', () {
      final s = deleteManySummary([
        spent(1, 25000, note: 'Lunch at Warteg Bahari'),
        spent(2, 18000, note: 'Coffee'),
      ]);
      expect(s.title, 'Delete 2 entries?');
      expect(
        s.body,
        'Lunch at Warteg Bahari and Coffee, Rp 43.000 in total. '
        "This can't be undone.",
      );
    });

    test('more than two name the first two and count the rest', () {
      final s = deleteManySummary([
        spent(1, 1000, note: 'A'),
        spent(2, 2000, note: 'B'),
        spent(3, 3000, note: 'C'),
        spent(4, 4000, note: 'D'),
      ]);
      expect(s.title, 'Delete 4 entries?');
      expect(
        s.body,
        "A, B and 2 more, Rp 10.000 in total. This can't be undone.",
      );
    });

    test('a transfer with a fee says the fee goes too', () {
      final s = deleteManySummary([
        spent(1, 25000, note: 'Lunch'),
        moved(1, 500000, fee: 2500),
      ]);
      expect(
        s.body,
        'Lunch and BCA → Cash, Rp 525.000 in total. '
        "Transfer fees are deleted too. This can't be undone.",
      );
      // Without a fee, nothing about fees.
      expect(
        deleteManySummary([moved(2, 100000)]).body,
        "BCA → Cash, Rp 100.000. This can't be undone.",
      );
    });
  });
}
