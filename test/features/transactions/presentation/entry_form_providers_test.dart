import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transactions/presentation/entry_form_providers.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late int cash;
  late int bca;

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(overrides: testOverrides(db));
    cash = await cashAccountId(db);
    bca = await bcaAccountId(db);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  // Flutter (Riverpod): `.future` of a FutureProvider completes with its
  // value. Listening first keeps the autoDispose provider alive meanwhile.
  Future<EntryValues?> start(EntryRef? target) {
    final provider = entryFormStartProvider(target);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    return container.read(provider.future);
  }

  Future<int> addSnack(int account) async => container
      .read(transactionRepositoryProvider)
      .add(
        amount: 18000,
        accountId: account,
        categoryId: await categoryId(db, 'Snacks'),
        occurredAt: DateTime(2026, 12, 18, 15),
        note: 'Coffee',
      );

  group('a new entry', () {
    test('starts as an expense today, on the first account', () async {
      final values = (await start(null))!;
      expect(values.mode, EntryMode.expense);
      expect(values.occurredAt, testNow);
      expect(values.amount, 0);
      expect(values.categoryId, isNull);
      expect(values.accountId, cash);
      // A transfer would go from that account to the next one.
      expect((values.fromAccountId, values.toAccountId), (cash, bca));
    });

    test('remembers the last account used', () async {
      await addSnack(bca);
      final values = (await start(null))!;
      expect(values.accountId, bca);
      expect((values.fromAccountId, values.toAccountId), (bca, cash));
    });

    test('skips a last-used account that is now archived', () async {
      final old = await container
          .read(accountRepositoryProvider)
          .add(
            name: 'GoPay',
            type: AccountType.ewallet,
            openingBalance: testOpeningBalance,
          );
      await addSnack(old);
      await container
          .read(accountRepositoryProvider)
          .setArchived(old, archived: true);
      expect((await start(null))!.accountId, cash);
    });
  });

  group('editing', () {
    test('a transaction loads its saved values', () async {
      final id = await addSnack(bca);
      final values = (await start(EntryRef.transaction(id)))!;
      expect(values.mode, EntryMode.expense);
      expect(values.amount, 18000);
      expect(values.note, 'Coffee');
      expect(values.categoryId, await categoryId(db, 'Snacks'));
      expect(values.accountId, bca);
      expect(values.occurredAt, DateTime(2026, 12, 18, 15));
    });

    test('a transfer loads its accounts and fee', () async {
      final id = await container
          .read(transferRepositoryProvider)
          .add(
            amount: 500000,
            fee: 2500,
            fromAccountId: bca,
            toAccountId: cash,
            occurredAt: DateTime(2026, 12, 19, 10),
            note: 'ATM withdrawal',
          );
      final values = (await start(EntryRef.transfer(id)))!;
      expect(values.mode, EntryMode.transfer);
      expect((values.amount, values.fee), (500000, 2500));
      expect((values.fromAccountId, values.toAccountId), (bca, cash));
      expect(values.note, 'ATM withdrawal');
    });

    test('a missing entry, or a transfer fee, gives null', () async {
      expect(await start(const EntryRef.transaction(999)), isNull);
      expect(await start(const EntryRef.transfer(999)), isNull);

      final transfer = await container
          .read(transferRepositoryProvider)
          .add(
            amount: 500000,
            fee: 2500,
            fromAccountId: bca,
            toAccountId: cash,
            occurredAt: DateTime(2026, 12, 19),
          );
      final feeId =
          (await container.read(transferRepositoryProvider).getById(transfer))!
              .feeTransactionId!;
      expect(await start(EntryRef.transaction(feeId)), isNull);
    });
  });
}
