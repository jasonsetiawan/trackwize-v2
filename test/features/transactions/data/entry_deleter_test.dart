import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/features/accounts/domain/balance_rule.dart';
import 'package:trackwize/features/transactions/data/entry_deleter.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository transactions;
  late TransferRepository transfers;
  late EntryDeleter deleter;
  final at = DateTime(2026, 12, 20, 12);

  setUp(() {
    db = openTestDatabase();
    transactions = TransactionRepository(db);
    transfers = TransferRepository(db);
    deleter = EntryDeleter(db, transactions, transfers);
  });

  tearDown(() => db.close());

  Future<int> addExpense(int amount) async => transactions.add(
    amount: amount,
    accountId: await cashAccountId(db),
    categoryId: await categoryId(db, 'Snacks'),
    occurredAt: at,
    note: '',
  );

  Future<int> addTransfer({int fee = 0}) async => transfers.add(
    amount: 500000,
    fee: fee,
    fromAccountId: await bcaAccountId(db),
    toAccountId: await cashAccountId(db),
    occurredAt: at,
    note: '',
  );

  test('deletes transactions and transfers, with their fees', () async {
    final lunch = await addExpense(25000);
    final coffee = await addExpense(18000);
    final kept = await addExpense(5000);
    final atm = await addTransfer(fee: 2500);

    await deleter.deleteAll([
      EntryRef.transaction(lunch),
      EntryRef.transaction(coffee),
      EntryRef.transfer(atm),
    ]);

    final left = await db.select(db.transactions).get();
    // The fee expense went with its transfer; only the kept one is left.
    expect([for (final t in left) t.id], [kept]);
    expect(await db.select(db.transfers).get(), isEmpty);
  });

  group('shortfalls', () {
    // Cash: Rp 10.000.000 + 500.000 (from BCA) − 9.800.000 (rent)
    // + 400.000 (pay) = 1.100.000.
    late int pay;
    late int atm;
    late int rent;
    late int cash;
    setUp(() async {
      cash = await cashAccountId(db);
      atm = await addTransfer(fee: 2500);
      rent = await addExpense(9800000);
      pay = await transactions.add(
        amount: 400000,
        accountId: cash,
        categoryId: await categoryId(db, 'Salary'),
        occurredAt: at,
      );
    });

    test('none when the delete leaves every account at 0 or above', () async {
      expect(await deleter.shortfalls([EntryRef.transaction(pay)]), isEmpty);
      // Deleting an expense only raises a balance.
      expect(await deleter.shortfalls([EntryRef.transaction(rent)]), isEmpty);
    });

    test('names an account a deleted transfer would push below 0', () async {
      // Spend down to Rp 100.000; without the 500.000 from BCA, Cash would
      // be at −400.000.
      await addExpense(1000000);
      expect(await deleter.shortfalls([EntryRef.transfer(atm)]), [
        BalanceShortfall(
          accountId: cash,
          accountName: 'Cash',
          before: 100000,
          after: -400000,
        ),
      ]);
    });

    test('adds up several entries, and counts a fee once', () async {
      await addExpense(1000000); // Cash down to Rp 100.000
      final fee = (await transfers.getById(atm))!.feeTransactionId!;
      final result = await deleter.shortfalls([
        EntryRef.transaction(pay),
        EntryRef.transfer(atm),
        EntryRef.transaction(fee), // goes with its transfer anyway
        EntryRef.transaction(pay), // listed twice
      ]);
      // Cash loses the pay (400.000) and the transfer (500.000) once each;
      // BCA gets the transfer and its fee back, so it isn't listed.
      expect(result.single.accountName, 'Cash');
      expect(result.single.after, 100000 - 900000);
    });

    test('a credit card is never listed', () async {
      final card = await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(name: 'Card', type: AccountType.credit),
          );
      final refund = await transactions.add(
        amount: 50000,
        accountId: card,
        categoryId: await categoryId(db, 'Salary'),
        occurredAt: at,
      );
      expect(await deleter.shortfalls([EntryRef.transaction(refund)]), isEmpty);
    });
  });

  test('deletes nothing if one of them fails', () async {
    final lunch = await addExpense(25000);
    final atm = await addTransfer(fee: 2500);
    final fee = (await transfers.getById(atm))!.feeTransactionId!;

    // A fee can't be deleted on its own, so the whole batch is refused.
    await expectLater(
      deleter.deleteAll([
        EntryRef.transaction(lunch),
        EntryRef.transaction(fee),
      ]),
      throwsA(isA<ValidationException>()),
    );

    final left = await db.select(db.transactions).get();
    expect([for (final t in left) t.id], containsAll([lunch, fee]));
    expect(await db.select(db.transfers).get(), hasLength(1));
  });
}
