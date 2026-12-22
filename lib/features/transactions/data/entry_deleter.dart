import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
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
}
