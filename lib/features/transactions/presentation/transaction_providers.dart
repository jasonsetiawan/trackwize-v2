import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/accounts/presentation/account_providers.dart';
import 'package:trackwize/features/categories/presentation/category_providers.dart';
import 'package:trackwize/features/report/data/report_repository.dart';
import 'package:trackwize/features/report/domain/report_models.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transactions/domain/month_entries.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

/// The month the Transactions screen shows. Starts at the current month.
//
// Flutter (Riverpod): a Notifier holds a piece of state (`state`) plus the
// methods allowed to change it, like a small class with private fields and
// public setters. Widgets watch the provider to read the month, and call
// `ref.read(selectedMonthProvider.notifier).next()` to change it.
class SelectedMonth extends Notifier<Month> {
  @override
  Month build() => Month.of(ref.watch(clockProvider)());

  void previous() => state = state.previous;
  void next() => state = state.next;

  /// Jumps to [month], e.g. to show an entry just saved in another month.
  void show(Month month) => state = month;
}

final selectedMonthProvider = NotifierProvider<SelectedMonth, Month>(
  SelectedMonth.new,
);

/// The entries picked for deleting on the Transactions screen. Empty means
/// not selecting: the screen shows the month and the + button.
class EntrySelection extends Notifier<Set<EntryRef>> {
  // Flutter (Riverpod): watching the month inside `build` makes this
  // provider rebuild, back to empty, whenever the month changes, so a
  // selection never spans months.
  @override
  Set<EntryRef> build() {
    ref.watch(selectedMonthProvider);
    return const {};
  }

  /// Adds [entry], or removes it if it was picked. Starts selecting when
  /// it's the first.
  void toggle(EntryRef entry) => state = state.contains(entry)
      ? ({...state}..remove(entry))
      : {...state, entry};

  void clear() => state = const {};
}

final entrySelectionProvider = NotifierProvider<EntrySelection, Set<EntryRef>>(
  EntrySelection.new,
);

// The per-month providers below are `.autoDispose`: when no screen shows
// that month any more, its database queries are closed instead of living on
// for every month you ever opened.

final monthTransactionsProvider = StreamProvider.autoDispose
    .family<List<Transaction>, Month>(
      (ref, month) =>
          ref.watch(transactionRepositoryProvider).watchMonth(month),
    );

final monthTransfersProvider = StreamProvider.autoDispose
    .family<List<Transfer>, Month>(
      (ref, month) => ref.watch(transferRepositoryProvider).watchMonth(month),
    );

/// Income, spending and net for the month (the header card).
final monthSummaryProvider = StreamProvider.autoDispose
    .family<MonthlySummary, Month>(
      (ref, month) => ref.watch(reportRepositoryProvider).watchSummary(month),
    );

/// The month's entries grouped by day, newest first (the list).
///
/// Combines four live queries; it has a value once all four do, and shows
/// the first error if any fails.
final monthDaysProvider = Provider.autoDispose
    .family<AsyncValue<List<DayGroup>>, Month>((ref, month) {
      final transactions = ref.watch(monthTransactionsProvider(month));
      final transfers = ref.watch(monthTransfersProvider(month));
      final categories = ref.watch(allCategoriesProvider);
      final accounts = ref.watch(allAccountsProvider);

      final parts = [transactions, transfers, categories, accounts];
      for (final part in parts) {
        // Flutter (Dart): `case` matches a pattern and binds its fields,
        // like `if let AsyncError { error, stack } = part` in Rust.
        if (part case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!parts.every((p) => p.hasValue)) return const AsyncLoading();

      return AsyncData(
        groupByDay(
          buildEntries(
            transactions: transactions.requireValue,
            transfers: transfers.requireValue,
            categories: {for (final c in categories.requireValue) c.id: c},
            accounts: {for (final a in accounts.requireValue) a.id: a},
          ),
        ),
      );
    });
