import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/accounts/domain/balance_rule.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_database.dart';

// The balance rule as the repositories apply it: a save that would leave a
// non-credit account below Rp 0 is refused and leaves the database as it was.

void main() {
  late AppDatabase db;
  late AccountRepository accounts;
  late TransactionRepository transactions;
  late TransferRepository transfers;
  late int cash;
  late int bca;
  late int food;
  late int salary;
  final day = DateTime(2026, 12, 20, 12);

  /// A blocked save: the exception, with the account and where it'd end.
  Matcher blocked(String name, int after) => throwsA(
    isA<InsufficientBalanceException>()
        .having((e) => e.shortfall.accountName, 'account', name)
        .having((e) => e.shortfall.after, 'after', after),
  );

  setUp(() async {
    // Cash holds Rp 257.000 and BCA Rp 5.000.000; nothing else.
    db = openTestDatabase(openingBalance: 0);
    accounts = AccountRepository(db);
    transactions = TransactionRepository(db);
    transfers = TransferRepository(db);
    cash = await cashAccountId(db);
    bca = await bcaAccountId(db);
    food = await categoryId(db, 'Food & Drinks');
    salary = await categoryId(db, 'Salary');
    await db.customStatement(
      'UPDATE accounts SET opening_balance = CASE name '
      "WHEN 'Cash' THEN 257000 WHEN 'BCA' THEN 5000000 END",
    );
  });
  tearDown(() => db.close());

  Future<Map<String, int>> balances() async => {
    for (final b in await accounts.watchBalances(includeArchived: true).first)
      b.account.name: b.balance,
  };

  Future<int> lunch(int amount, {int? accountId}) => transactions.add(
    amount: amount,
    accountId: accountId ?? cash,
    categoryId: food,
    occurredAt: day,
  );

  group('transactions', () {
    test('an expense up to the balance is saved', () async {
      await lunch(257000);
      expect((await balances())['Cash'], 0);
    });

    test('an expense past the balance is refused and not saved', () async {
      await expectLater(lunch(300000), blocked('Cash', -43000));
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('income is always fine', () async {
      await transactions.add(
        amount: 1,
        accountId: cash,
        categoryId: salary,
        occurredAt: day,
      );
    });

    test('editing an amount up past the balance is refused', () async {
      final id = await lunch(100000);
      await expectLater(
        transactions.update(
          id,
          amount: 400000,
          accountId: cash,
          categoryId: food,
          occurredAt: day,
        ),
        blocked('Cash', -143000),
      );
      expect((await transactions.getById(id))!.amount, 100000);
    });

    test('moving an expense to an account that can\'t cover it', () async {
      final id = await lunch(1000000, accountId: bca);
      await expectLater(
        transactions.update(
          id,
          amount: 1000000,
          accountId: cash,
          categoryId: food,
          occurredAt: day,
        ),
        blocked('Cash', -743000),
      );
      expect((await transactions.getById(id))!.accountId, bca);
    });

    test('turning income into an expense counts against the balance', () async {
      final id = await transactions.add(
        amount: 200000,
        accountId: cash,
        categoryId: salary,
        occurredAt: day,
      );
      await lunch(400000);
      // Without that income, Cash can't pay for the lunch.
      await expectLater(
        transactions.update(
          id,
          amount: 200000,
          accountId: cash,
          categoryId: food,
          occurredAt: day,
        ),
        blocked('Cash', -343000),
      );
    });

    test(
      'an account already below Rp 0 may be made better, not worse',
      () async {
        // Possible before M5a: set Cash below 0 directly.
        await db.customStatement(
          "UPDATE accounts SET opening_balance = -50000 WHERE name = 'Cash'",
        );
        await expectLater(lunch(1), blocked('Cash', -50001));
        await transactions.add(
          amount: 20000,
          accountId: cash,
          categoryId: salary,
          occurredAt: day,
        );
        expect((await balances())['Cash'], -30000);
      },
    );

    test('a credit card may go below Rp 0', () async {
      final card = await accounts.add(
        name: 'BCA Card',
        type: AccountType.credit,
      );
      await lunch(2350000, accountId: card);
      expect((await balances())['BCA Card'], -2350000);
    });

    test('future-dated entries count (the final balance)', () async {
      await lunch(200000);
      // A later-dated expense is still taken from today's Rp 57.000.
      await expectLater(
        transactions.add(
          amount: 60000,
          accountId: cash,
          categoryId: food,
          occurredAt: DateTime(2027, 1, 5),
        ),
        blocked('Cash', -3000),
      );
    });

    test('deleting is never blocked', () async {
      final pay = await transactions.add(
        amount: 500000,
        accountId: cash,
        categoryId: salary,
        occurredAt: day,
      );
      await lunch(700000);
      await transactions.delete(pay);
      expect((await balances())['Cash'], -443000);
    });
  });

  group('transfers', () {
    test('the amount plus the fee must be covered', () async {
      await expectLater(
        transfers.add(
          amount: 250000,
          fee: 7500,
          fromAccountId: cash,
          toAccountId: bca,
          occurredAt: day,
        ),
        blocked('Cash', -500),
      );
      // Neither the transfer nor its fee expense was saved.
      expect(await db.select(db.transfers).get(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);

      await transfers.add(
        amount: 250000,
        fee: 7000,
        fromAccountId: cash,
        toAccountId: bca,
        occurredAt: day,
      );
      expect((await balances())['Cash'], 0);
    });

    test('an edit that drains the receiver is refused', () async {
      final id = await transfers.add(
        amount: 1000000,
        fromAccountId: bca,
        toAccountId: cash,
        occurredAt: day,
      );
      await lunch(1200000);
      // Sending less to Cash would leave it short for the lunch.
      await expectLater(
        transfers.update(
          id,
          amount: 500000,
          fee: 2500,
          fromAccountId: bca,
          toAccountId: cash,
          occurredAt: day,
        ),
        blocked('Cash', -443000),
      );
      final kept = (await transfers.getById(id))!;
      expect((kept.amount, kept.fee), (1000000, 0));
      expect(await db.select(db.transactions).get(), hasLength(1));
    });

    test('paying a credit card bill from the bank', () async {
      final card = await accounts.add(
        name: 'BCA Card',
        type: AccountType.credit,
        openingBalance: -2350000,
      );
      await transfers.add(
        amount: 2350000,
        fromAccountId: bca,
        toAccountId: card,
        occurredAt: day,
      );
      expect(await balances(), {'Cash': 257000, 'BCA': 2650000, 'BCA Card': 0});
    });
  });

  group('account edits', () {
    Future<void> edit(
      int id, {
      required AccountType type,
      required int openingBalance,
    }) async {
      final a = (await accounts.getById(id))!;
      await accounts.update(
        id,
        name: a.name,
        type: type,
        openingBalance: openingBalance,
        iconKey: a.iconKey,
        colorValue: a.colorValue,
      );
    }

    test(
      'lowering an opening balance past what was spent is refused',
      () async {
        await lunch(200000);
        await expectLater(
          edit(cash, type: AccountType.cash, openingBalance: 150000),
          blocked('Cash', -50000),
        );
        expect((await accounts.getById(cash))!.openingBalance, 257000);
        await edit(cash, type: AccountType.cash, openingBalance: 200000);
        expect((await balances())['Cash'], 0);
      },
    );

    test('a card still owed can\'t become another type', () async {
      final card = await accounts.add(
        name: 'BCA Card',
        type: AccountType.credit,
        openingBalance: -100000,
      );
      // Owed: Rp 100.000 at the start plus Rp 50.000 spent. Even with the
      // opening balance set to Rp 0, the spending leaves it below Rp 0.
      await lunch(50000, accountId: card);
      await expectLater(
        edit(card, type: AccountType.bank, openingBalance: 0),
        blocked('BCA Card', -50000),
      );
      expect((await accounts.getById(card))!.type, AccountType.credit);
    });

    test('a paid-off card may become another type', () async {
      final card = await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              name: 'Old card',
              type: AccountType.credit,
              openingBalance: const Value(0),
            ),
          );
      await edit(card, type: AccountType.bank, openingBalance: 0);
      expect((await accounts.getById(card))!.type, AccountType.bank);
    });
  });
}
