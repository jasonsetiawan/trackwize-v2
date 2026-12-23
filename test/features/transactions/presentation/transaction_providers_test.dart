import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter (Riverpod 3): less common types such as ProviderListenable live in
// misc.dart rather than the main import.
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/accounts/presentation/account_providers.dart';
import 'package:trackwize/features/categories/presentation/category_providers.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transactions/domain/month_entries.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  final december = Month(2026, 12);

  setUp(() {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        // "Today" is 20 December 2026 in these tests.
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 20, 9)),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// Waits for [month]'s day groups to satisfy [ready], then returns them.
  //
  // Flutter (Riverpod): `listen` subscribes like a widget would, which also
  // keeps an autoDispose provider alive while the test waits on it.
  Future<List<DayGroup>> daysWhen(
    Month month,
    bool Function(List<DayGroup>) ready,
  ) {
    final done = Completer<List<DayGroup>>();
    final sub = container.listen(monthDaysProvider(month), (_, next) {
      if (next case AsyncData(:final value) when ready(value)) {
        if (!done.isCompleted) done.complete(value);
      }
    }, fireImmediately: true);
    return done.future
        .timeout(const Duration(seconds: 5))
        .whenComplete(sub.close);
  }

  /// The first value of a stream provider.
  //
  // Flutter (Riverpod 3): a provider that nothing listens to is paused, so
  // its `.future` would never complete. Listening first, as a widget would,
  // starts it.
  Future<T> valueOf<T>(ProviderListenable<AsyncValue<T>> provider) {
    final done = Completer<T>();
    final sub = container.listen(provider, (_, next) {
      if (next case AsyncData(:final value) when !done.isCompleted) {
        done.complete(value);
      }
    }, fireImmediately: true);
    return done.future
        .timeout(const Duration(seconds: 5))
        .whenComplete(sub.close);
  }

  group('selectedMonthProvider', () {
    test('starts at the current month and steps both ways', () {
      expect(container.read(selectedMonthProvider), december);
      final notifier = container.read(selectedMonthProvider.notifier);
      notifier.next();
      expect(container.read(selectedMonthProvider), Month(2027, 1));
      notifier
        ..previous()
        ..previous();
      expect(container.read(selectedMonthProvider), Month(2026, 11));
      notifier.show(Month(2025, 3));
      expect(container.read(selectedMonthProvider), Month(2025, 3));
    });
  });

  group('entrySelectionProvider', () {
    const lunch = EntryRef.transaction(1);
    const atm = EntryRef.transfer(1);

    test('starts empty; toggling picks and unpicks', () {
      // Keeps the provider alive between reads, as the screen would.
      final sub = container.listen(entrySelectionProvider, (_, _) {});
      addTearDown(sub.close);
      final selection = container.read(entrySelectionProvider.notifier);
      expect(container.read(entrySelectionProvider), isEmpty);

      selection
        ..toggle(lunch)
        ..toggle(atm);
      // A transaction and a transfer with the same id are different rows.
      expect(container.read(entrySelectionProvider), {lunch, atm});

      selection.toggle(lunch);
      expect(container.read(entrySelectionProvider), {atm});
      selection.clear();
      expect(container.read(entrySelectionProvider), isEmpty);
    });

    test('changing the month clears it', () {
      final sub = container.listen(entrySelectionProvider, (_, _) {});
      addTearDown(sub.close);
      container.read(entrySelectionProvider.notifier).toggle(lunch);

      container.read(selectedMonthProvider.notifier).previous();
      expect(container.read(entrySelectionProvider), isEmpty);
    });
  });

  group('monthDaysProvider', () {
    test('an empty month has no days', () async {
      expect(await daysWhen(december, (_) => true), isEmpty);
    });

    test('groups the month\'s entries and updates live', () async {
      final cash = await cashAccountId(db);
      final bca = await bcaAccountId(db);
      final transactions = container.read(transactionRepositoryProvider);
      await transactions.add(
        amount: 25000,
        accountId: cash,
        categoryId: await categoryId(db, 'Food & Drinks'),
        occurredAt: DateTime(2026, 12, 20, 12),
        note: 'Lunch at Warteg Bahari',
      );
      await container
          .read(transferRepositoryProvider)
          .add(
            amount: 500000,
            fee: 2500,
            fromAccountId: bca,
            toAccountId: cash,
            occurredAt: DateTime(2026, 12, 19, 18),
          );
      // November: must not appear in December.
      await transactions.add(
        amount: 99000,
        accountId: cash,
        categoryId: await categoryId(db, 'Snacks'),
        occurredAt: DateTime(2026, 11, 30, 23),
      );

      final days = await daysWhen(december, (d) => d.length == 2);
      expect(days.map((d) => d.day), [
        DateTime(2026, 12, 20),
        DateTime(2026, 12, 19),
      ]);
      expect(days.first.total, -25000);
      // The fee shows inside the transfer row, not as its own row.
      expect(days.last.entries.single, isA<TransferEntry>());
      expect(days.last.total, -2500);

      // A new entry appears without asking again.
      await transactions.add(
        amount: 18000,
        accountId: cash,
        categoryId: await categoryId(db, 'Snacks'),
        occurredAt: DateTime(2026, 12, 18, 8),
      );
      final updated = await daysWhen(december, (d) => d.length == 3);
      expect(updated.last.day, DateTime(2026, 12, 18));
    });
  });

  test('monthSummaryProvider counts the fee as spending', () async {
    await container
        .read(transferRepositoryProvider)
        .add(
          amount: 500000,
          fee: 2500,
          fromAccountId: await bcaAccountId(db),
          toAccountId: await cashAccountId(db),
          occurredAt: DateTime(2026, 12, 19),
        );
    final summary = await valueOf(monthSummaryProvider(december));
    expect((summary.income, summary.expense), (0, 2500));
  });

  test('pickers get active accounts and categories of one kind', () async {
    final accounts = await valueOf(activeAccountsProvider);
    expect(accounts.map((a) => a.name), ['Cash', 'BCA']);

    final income = await valueOf(categoriesProvider(CategoryKind.income));
    expect(income.map((c) => c.name), [
      'Salary',
      'Bonus',
      'Interest',
      'Gift',
      'Other Income',
    ]);
  });

  test('balances include every visible account', () async {
    final balances = await valueOf(accountBalancesProvider);
    expect(balances.map((b) => (b.account.name, b.balance)), [
      ('Cash', testOpeningBalance),
      ('BCA', testOpeningBalance),
    ]);
  });
}
