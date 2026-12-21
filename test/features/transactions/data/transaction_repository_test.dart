import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository repo;
  late int cash;
  late int snacks;
  late int salary;

  setUp(() async {
    db = openTestDatabase();
    repo = TransactionRepository(db);
    cash = await cashAccountId(db);
    snacks = await categoryId(db, 'Snacks');
    salary = await categoryId(db, 'Salary');
  });
  tearDown(() => db.close());

  test('add takes the kind from the category and trims the note', () async {
    final id = await repo.add(
      amount: 12000,
      accountId: cash,
      categoryId: salary,
      occurredAt: DateTime(2026, 12, 5),
      note: '  ',
    );
    final t = await repo.getById(id);
    expect(t!.kind, CategoryKind.income);
    expect(t.note, isNull);
    expect(t.source, TransactionSource.manual);
  });

  test('lastUsedAccountId: the account of the latest added entry', () async {
    expect(await repo.lastUsedAccountId(), isNull);
    final bca = await bcaAccountId(db);
    Future<void> addOn(int account, DateTime at) => repo.add(
      amount: 1000,
      accountId: account,
      categoryId: snacks,
      occurredAt: at,
    );
    await addOn(bca, DateTime(2026, 12, 20));
    // Added later but dated earlier: "last used" is about when you added it.
    await addOn(cash, DateTime(2026, 11, 1));
    expect(await repo.lastUsedAccountId(), cash);
  });

  test('keeps source and raw payload', () async {
    final id = await repo.add(
      amount: 50000,
      accountId: cash,
      categoryId: snacks,
      occurredAt: DateTime(2026, 12, 5),
      source: TransactionSource.ocr,
      rawPayload: 'INDOMARET 50.000',
    );
    final t = await repo.getById(id);
    expect(t!.source, TransactionSource.ocr);
    expect(t.rawPayload, 'INDOMARET 50.000');
  });

  test('rejects a zero or negative amount', () async {
    for (final amount in [0, -1]) {
      await expectLater(
        repo.add(
          amount: amount,
          accountId: cash,
          categoryId: snacks,
          occurredAt: DateTime(2026, 12),
        ),
        throwsA(isA<ValidationException>()),
      );
    }
  });

  test('rejects an unknown category', () async {
    await expectLater(
      repo.add(
        amount: 1000,
        accountId: cash,
        categoryId: 999,
        occurredAt: DateTime(2026, 12),
      ),
      throwsA(isA<ValidationException>()),
    );
  });

  test('update replaces the fields and re-derives the kind', () async {
    final id = await repo.add(
      amount: 1000,
      accountId: cash,
      categoryId: snacks,
      occurredAt: DateTime(2026, 12, 1),
    );
    await repo.update(
      id,
      amount: 2000,
      accountId: cash,
      categoryId: salary,
      occurredAt: DateTime(2026, 12, 2),
      note: 'fixed',
    );
    final t = await repo.getById(id);
    expect(t!.amount, 2000);
    expect(t.kind, CategoryKind.income);
    expect(t.occurredAt, DateTime(2026, 12, 2));
    expect(t.note, 'fixed');
  });

  test('delete removes the row', () async {
    final id = await repo.add(
      amount: 1000,
      accountId: cash,
      categoryId: snacks,
      occurredAt: DateTime(2026, 12),
    );
    await repo.delete(id);
    expect(await repo.getById(id), isNull);
  });

  test('watchMonth returns only that month, newest first', () async {
    Future<void> add(DateTime at) => repo.add(
      amount: 1000,
      accountId: cash,
      categoryId: snacks,
      occurredAt: at,
    );
    await add(DateTime(2026, 11, 30, 23, 59, 59)); // last moment of Nov
    await add(DateTime(2026, 12)); // first moment of Dec
    await add(DateTime(2026, 12, 15));
    await add(DateTime(2027)); // first moment of Jan

    final dec = await repo.watchMonth(Month(2026, 12)).first;
    expect(dec.map((t) => t.occurredAt), [
      DateTime(2026, 12, 15),
      DateTime(2026, 12),
    ]);
  });

  test('a transfer fee cannot be edited or deleted directly', () async {
    final bank = await bcaAccountId(db);
    final transferId = await TransferRepository(db).add(
      amount: 100000,
      fee: 2500,
      fromAccountId: bank,
      toAccountId: cash,
      occurredAt: DateTime(2026, 12, 3),
    );
    final transfer = await TransferRepository(db).getById(transferId);
    final feeId = transfer!.feeTransactionId!;

    expect(await repo.isTransferFee(feeId), isTrue);
    await expectLater(repo.delete(feeId), throwsA(isA<ValidationException>()));
    await expectLater(
      repo.update(
        feeId,
        amount: 1,
        accountId: cash,
        categoryId: snacks,
        occurredAt: DateTime(2026, 12),
      ),
      throwsA(isA<ValidationException>()),
    );
    expect((await repo.getById(feeId))!.amount, 2500);
  });

  test('watchMonth emits again after a change', () async {
    final stream = repo.watchMonth(Month(2026, 12));
    // Flutter: `emitsInOrder` checks the successive values of a Stream.
    final expectation = expectLater(
      stream.map((list) => list.length),
      emitsInOrder([0, 1]),
    );
    // Give the first query a moment to emit before inserting.
    await pumpEventQueue();
    await repo.add(
      amount: 1000,
      accountId: cash,
      categoryId: snacks,
      occurredAt: DateTime(2026, 12, 9),
    );
    await expectation;
  });
}
