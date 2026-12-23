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
    // Empty accounts, like a new install, so balances are easy to follow.
    db = openTestDatabase(openingBalance: 0);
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
        name: '  GoPay  ',
        type: AccountType.ewallet,
        openingBalance: 500000,
      );
      final gopay = await accounts.getById(id);
      expect(gopay!.name, 'GoPay');
      expect(gopay.sortOrder, 2);
      final names = (await accounts.watchAll().first).map((a) => a.name);
      expect(names, ['Cash', 'BCA', 'GoPay']);
    });

    test('starts with its type\'s icon and colour', () async {
      final id = await accounts.add(name: 'GoPay', type: AccountType.ewallet);
      final gopay = await accounts.getById(id);
      expect(gopay!.iconKey, AccountType.ewallet.defaultIconKey);
      expect(gopay.colorValue, AccountType.ewallet.defaultColorValue);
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

  group('add, more', () {
    test('takes an icon and colour the owner picked', () async {
      final id = await accounts.add(
        name: 'Jago',
        type: AccountType.bank,
        iconKey: 'savings',
        colorValue: 0xFF00838F,
      );
      final jago = (await accounts.getById(id))!;
      expect((jago.iconKey, jago.colorValue), ('savings', 0xFF00838F));
    });

    test(
      'a credit card starts owing; other types can\'t start below 0',
      () async {
        final card = await accounts.add(
          name: 'BCA Card',
          type: AccountType.credit,
          openingBalance: -2350000,
        );
        expect((await accounts.getById(card))!.openingBalance, -2350000);
        expect((await balances())['BCA Card'], -2350000);
        await expectLater(
          accounts.add(
            name: 'Jago',
            type: AccountType.bank,
            openingBalance: -1,
          ),
          throwsA(isA<ValidationException>()),
        );
      },
    );
  });

  group('update', () {
    late int gopay;
    setUp(() async {
      gopay = await accounts.add(name: 'GoPay', type: AccountType.ewallet);
    });

    Future<void> update({
      String name = 'GoPay',
      AccountType type = AccountType.ewallet,
      int openingBalance = 0,
      String iconKey = 'smartphone',
      int colorValue = 0xFF6A1B9A,
    }) => accounts.update(
      gopay,
      name: name,
      type: type,
      openingBalance: openingBalance,
      iconKey: iconKey,
      colorValue: colorValue,
    );

    test('replaces every editable field', () async {
      await update(
        name: ' OVO ',
        openingBalance: 75000,
        iconKey: 'star',
        colorValue: 0xFFAD1457,
      );
      final ovo = (await accounts.getById(gopay))!;
      expect(
        (ovo.name, ovo.type, ovo.openingBalance, ovo.iconKey, ovo.colorValue),
        ('OVO', AccountType.ewallet, 75000, 'star', 0xFFAD1457),
      );
      // Its place and archived state are untouched.
      expect((ovo.sortOrder, ovo.isArchived), (2, false));
    });

    test('keeping its own name is fine; taking another\'s is not', () async {
      await update(iconKey: 'star');
      await expectLater(
        update(name: 'Cash'),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        update(name: '  '),
        throwsA(isA<ValidationException>()),
      );
    });

    test('a non-credit opening balance can\'t be below 0', () async {
      await expectLater(
        update(openingBalance: -5000),
        throwsA(isA<ValidationException>()),
      );
      await update(type: AccountType.credit, openingBalance: -5000);
      expect((await balances())['GoPay'], -5000);
    });

    test('a missing account is reported', () async {
      await expectLater(
        accounts.update(
          999,
          name: 'Ghost',
          type: AccountType.cash,
          openingBalance: 0,
          iconKey: 'star',
          colorValue: 0xFF455A64,
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  test('reorder saves the new order', () async {
    final cash = await cashAccountId(db);
    final bca = await bcaAccountId(db);
    final gopay = await accounts.add(name: 'GoPay', type: AccountType.ewallet);
    await accounts.reorder([gopay, cash, bca]);
    expect((await accounts.getAll()).map((a) => a.name), [
      'GoPay',
      'Cash',
      'BCA',
    ]);
    // Balances (Portfolio) follow the same order.
    expect((await balances()).keys, ['GoPay', 'Cash', 'BCA']);
  });

  group('archive', () {
    test('works at any balance and can be undone', () async {
      final bca = await bcaAccountId(db);
      await accounts.update(
        bca,
        name: 'BCA',
        type: AccountType.bank,
        openingBalance: 5000,
        iconKey: 'account_balance',
        colorValue: 0xFF1565C0,
      );
      await accounts.setArchived(bca, archived: true);
      expect(await balances(), {'Cash': 0});
      await accounts.setArchived(bca, archived: false);
      expect(await balances(), {'Cash': 0, 'BCA': 5000});
    });

    test('the last active account can\'t be archived', () async {
      final cash = await cashAccountId(db);
      final bca = await bcaAccountId(db);
      await accounts.setArchived(bca, archived: true);
      await expectLater(
        accounts.setArchived(cash, archived: true),
        throwsA(isA<ValidationException>()),
      );
      expect((await accounts.getAll()).map((a) => a.name), ['Cash']);
    });
  });

  test('archived accounts are hidden unless asked for', () async {
    final id = await accounts.add(name: 'Old', type: AccountType.ewallet);
    await accounts.setArchived(id, archived: true);
    expect((await accounts.watchAll().first).map((a) => a.name), [
      'Cash',
      'BCA',
    ]);
    expect(
      (await accounts.watchAll(includeArchived: true).first).map((a) => a.name),
      ['Cash', 'BCA', 'Old'],
    );
    // The one-off read gives the same lists.
    expect((await accounts.getAll()).map((a) => a.name), ['Cash', 'BCA']);
    expect((await accounts.getAll(includeArchived: true)).map((a) => a.name), [
      'Cash',
      'BCA',
      'Old',
    ]);
    expect(await balances(), {'Cash': 0, 'BCA': 0});
    expect(await balances(includeArchived: true), {
      'Cash': 0,
      'BCA': 0,
      'Old': 0,
    });
  });

  group('balances', () {
    late int cash;
    late int bank;
    late int salary;
    late int snacks;

    setUp(() async {
      cash = await cashAccountId(db);
      bank = await accounts.add(
        name: 'Jago',
        type: AccountType.bank,
        openingBalance: 1000000,
      );
      salary = await categoryId(db, 'Salary');
      snacks = await categoryId(db, 'Snacks');
    });

    test('start at the opening balance', () async {
      expect(await balances(), {'Cash': 0, 'BCA': 0, 'Jago': 1000000});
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
      expect(await balances(), {'Cash': 0, 'BCA': 0, 'Jago': 5985000});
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
        expect(await balances(), {'Cash': 200000, 'BCA': 0, 'Jago': 797500});
        final after = totalBalance(await accounts.watchBalances().first);
        expect(before - after, 2500);
      },
    );
  });
}
