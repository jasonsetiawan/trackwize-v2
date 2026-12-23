import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late TransferRepository repo;
  late int cash;
  late int bank;
  late int ewallet;
  late int fees;
  final day = DateTime(2026, 12, 10);

  setUp(() async {
    db = openTestDatabase();
    repo = TransferRepository(db);
    cash = await cashAccountId(db);
    bank = await bcaAccountId(db);
    ewallet = await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            name: 'GoPay',
            type: AccountType.ewallet,
            openingBalance: const Value(testOpeningBalance),
          ),
        );
    fees = await categoryId(db, 'Fees');
  });
  tearDown(() => db.close());

  Future<List<Transaction>> allTransactions() =>
      db.select(db.transactions).get();

  test('without a fee, no transaction is created', () async {
    final id = await repo.add(
      amount: 100000,
      fromAccountId: bank,
      toAccountId: cash,
      occurredAt: day,
    );
    final t = await repo.getById(id);
    expect(t!.fee, 0);
    expect(t.feeTransactionId, isNull);
    expect(await allTransactions(), isEmpty);
  });

  test('a fee creates a linked Fees expense on the sending account', () async {
    final id = await repo.add(
      amount: 1000000,
      fee: 2500,
      fromAccountId: bank,
      toAccountId: ewallet,
      occurredAt: day,
    );
    final transfer = await repo.getById(id);
    final fee = (await allTransactions()).single;
    expect(transfer!.feeTransactionId, fee.id);
    expect(fee.amount, 2500);
    expect(fee.kind, CategoryKind.expense);
    expect(fee.categoryId, fees);
    expect(fee.accountId, bank);
    expect(fee.occurredAt, day);
  });

  test('validates amount, fee and accounts', () async {
    final cases = [
      () => repo.add(
        amount: 0,
        fromAccountId: bank,
        toAccountId: cash,
        occurredAt: day,
      ),
      () => repo.add(
        amount: 1000,
        fee: -1,
        fromAccountId: bank,
        toAccountId: cash,
        occurredAt: day,
      ),
      () => repo.add(
        amount: 1000,
        fromAccountId: bank,
        toAccountId: bank,
        occurredAt: day,
      ),
    ];
    for (final call in cases) {
      await expectLater(call(), throwsA(isA<ValidationException>()));
    }
    expect(await db.select(db.transfers).get(), isEmpty);
  });

  group('update', () {
    test('fee 0 → 2500 → 5000 → 0 keeps one fee transaction in sync', () async {
      final id = await repo.add(
        amount: 100000,
        fromAccountId: bank,
        toAccountId: cash,
        occurredAt: day,
      );

      await repo.update(
        id,
        amount: 100000,
        fee: 2500,
        fromAccountId: bank,
        toAccountId: cash,
        occurredAt: day,
      );
      var fee = (await allTransactions()).single;
      expect(fee.amount, 2500);
      expect((await repo.getById(id))!.feeTransactionId, fee.id);

      // Changing the sender and date moves the fee with it.
      final later = DateTime(2026, 12, 20);
      await repo.update(
        id,
        amount: 100000,
        fee: 5000,
        fromAccountId: ewallet,
        toAccountId: cash,
        occurredAt: later,
      );
      fee = (await allTransactions()).single;
      expect(fee.amount, 5000);
      expect(fee.accountId, ewallet);
      expect(fee.occurredAt, later);

      await repo.update(
        id,
        amount: 100000,
        fromAccountId: ewallet,
        toAccountId: cash,
        occurredAt: later,
      );
      expect(await allTransactions(), isEmpty);
      final t = await repo.getById(id);
      expect(t!.fee, 0);
      expect(t.feeTransactionId, isNull);
    });

    test('a missing transfer is reported', () async {
      await expectLater(
        repo.update(
          999,
          amount: 1,
          fromAccountId: bank,
          toAccountId: cash,
          occurredAt: day,
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  test('delete removes the transfer and its fee', () async {
    final id = await repo.add(
      amount: 100000,
      fee: 2500,
      fromAccountId: bank,
      toAccountId: cash,
      occurredAt: day,
    );
    await repo.delete(id);
    expect(await repo.getById(id), isNull);
    expect(await allTransactions(), isEmpty);
  });

  test('watchMonth returns only that month', () async {
    for (final at in [DateTime(2026, 11, 30), day, DateTime(2027)]) {
      await repo.add(
        amount: 1000,
        fromAccountId: bank,
        toAccountId: cash,
        occurredAt: at,
      );
    }
    final dec = await repo.watchMonth(Month(2026, 12)).first;
    expect(dec.map((t) => t.occurredAt), [day]);
  });
}
