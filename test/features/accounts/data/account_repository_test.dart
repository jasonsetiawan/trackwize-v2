import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AccountRepository accounts;
  late TransactionRepository transactions;
  late TransferRepository transfers;
  final day = DateTime(2026, 12, 10);

  setUp(() {
    db = openTestDatabase();
    accounts = AccountRepository(db);
    transactions = TransactionRepository(db);
    transfers = TransferRepository(db);
  });
  tearDown(() => db.close());

  /// Balances keyed by account name. `.first` takes the stream's current
  /// value, which is how tests read a `watch` query once.
  Future<Map<String, int>> balances({bool includeArchived = false}) async {
    final list = await accounts
        .watchBalances(includeArchived: includeArchived)
        .first;
    return {for (final b in list) b.account.name: b.balance};
  }

  group('add', () {
    test('appends with the next sort order', () async {
      final id = await accounts.add(
        name: '  BCA  ',
        type: AccountType.bank,
        openingBalance: 500000,
      );
      final bca = await accounts.getById(id);
      expect(bca!.name, 'BCA');
      expect(bca.sortOrder, 1);
      final names = (await accounts.watchAll().first).map((a) => a.name);
      expect(names, ['Cash', 'BCA']);
    });

    test('rejects blank and duplicate names', () async {
      await expectLater(
        accounts.add(name: ' ', type: AccountType.cash),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        accounts.add(name: 'Cash', type: AccountType.cash),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  test('archived accounts are hidden unless asked for', () async {
    final id = await accounts.add(name: 'Old', type: AccountType.ewallet);
    await accounts.setArchived(id, archived: true);
    expect((await accounts.watchAll().first).map((a) => a.name), ['Cash']);
    expect(
      (await accounts.watchAll(includeArchived: true).first).map((a) => a.name),
      ['Cash', 'Old'],
    );
    expect(await balances(), {'Cash': 0});
    expect(await balances(includeArchived: true), {'Cash': 0, 'Old': 0});
  });

  group('balances', () {
    late int cash;
    late int bank;
    late int salary;
    late int snacks;

    setUp(() async {
      cash = await cashAccountId(db);
      bank = await accounts.add(
        name: 'BCA',
        type: AccountType.bank,
        openingBalance: 1000000,
      );
      salary = await categoryId(db, 'Salary');
      snacks = await categoryId(db, 'Snacks');
    });

    test('start at the opening balance', () async {
      expect(await balances(), {'Cash': 0, 'BCA': 1000000});
    });

    test('income adds and expenses subtract', () async {
      await transactions.add(
        amount: 5000000,
        accountId: bank,
        categoryId: salary,
        occurredAt: day,
      );
      await transactions.add(
        amount: 15000,
        accountId: bank,
        categoryId: snacks,
        occurredAt: day,
      );
      expect(await balances(), {'Cash': 0, 'BCA': 5985000});
    });

    test(
      'a transfer with a fee moves money and lowers wealth by the fee',
      () async {
        final before = totalBalance(await accounts.watchBalances().first);
        await transfers.add(
          amount: 200000,
          fee: 2500,
          fromAccountId: bank,
          toAccountId: cash,
          occurredAt: day,
        );
        expect(await balances(), {'Cash': 200000, 'BCA': 797500});
        final after = totalBalance(await accounts.watchBalances().first);
        expect(before - after, 2500);
      },
    );
  });
}
