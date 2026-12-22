import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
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
