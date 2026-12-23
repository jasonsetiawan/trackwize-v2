import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/features/accounts/data/balance_guard.dart';
import 'package:trackwize/features/accounts/domain/balance_rule.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

final entryDeleterProvider = Provider<EntryDeleter>(
  (ref) => EntryDeleter(
    ref.watch(appDatabaseProvider),
    ref.watch(transactionRepositoryProvider),
    ref.watch(transferRepositoryProvider),
  ),
);

/// Deletes several list entries at once: transactions and transfers, each
/// transfer with its fee (D16).
class EntryDeleter {
  EntryDeleter(this._db, this._transactions, this._transfers);

  final AppDatabase _db;
  final TransactionRepository _transactions;
  final TransferRepository _transfers;

  /// Deletes every entry in [refs], or none if one fails.
  //
  // Flutter (Drift): each repository delete runs in its own transaction.
  // Called inside this outer one, they join it (Drift nests them as
  // savepoints), so the whole batch commits or rolls back together, like
  // one `BEGIN … COMMIT` around the loop.
  Future<void> deleteAll(Iterable<EntryRef> refs) => _db.transaction(() async {
    for (final ref in refs) {
      switch (ref.type) {
        case EntryType.transaction:
          await _transactions.delete(ref.id);
        case EntryType.transfer:
          await _transfers.delete(ref.id);
      }
    }
  });

  /// The accounts that deleting [refs] would push below what the balance
  /// rule allows, in display order, for the delete sheet's warning ("BCA
  /// would go to -Rp 1.250.000"). Empty when the delete is harmless.
  ///
  /// Deleting is never blocked (M5a): a deleted salary may have paid for
  /// later expenses, and the owner may be fixing exactly that. This only
  /// reads; nothing is written.
  Future<List<BalanceShortfall>> shortfalls(Iterable<EntryRef> refs) async {
    final unique = refs.toSet();
    final transferIds = [
      for (final r in unique)
        if (r.type == EntryType.transfer) r.id,
    ];
    final transactionIds = [
      for (final r in unique)
        if (r.type == EntryType.transaction) r.id,
    ];

    // How much each account's balance changes, by account id.
    final change = <int, int>{};
    void add(int accountId, int amount) =>
        change[accountId] = (change[accountId] ?? 0) + amount;

    final transfers = await (_db.select(
      _db.transfers,
    )..where((tr) => tr.id.isIn(transferIds))).get();
    final feeIds = <int>{};
    for (final tr in transfers) {
      // The money and the fee go back to the sender; the receiver loses it.
      add(tr.fromAccountId, tr.amount + tr.fee);
      add(tr.toAccountId, -tr.amount);
      if (tr.feeTransactionId case final id?) feeIds.add(id);
    }

    final transactions = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.isIn(transactionIds))).get();
    for (final t in transactions) {
      if (feeIds.contains(t.id)) continue; // counted with its transfer
      // Deleting income lowers the balance; deleting an expense raises it.
      add(t.accountId, t.kind == CategoryKind.income ? -t.amount : t.amount);
    }

    return [
      for (final b in await selectBalances(_db, includeArchived: true).get())
        if (change[b.account.id] case final delta?
            when !balanceChangeAllowed(
              type: b.account.type,
              before: b.balance,
              after: b.balance + delta,
            ))
          BalanceShortfall(
            accountId: b.account.id,
            accountName: b.account.name,
            before: b.balance,
            after: b.balance + delta,
          ),
    ];
  }
}
