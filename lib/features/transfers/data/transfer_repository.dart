import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/accounts/data/balance_guard.dart';

final transferRepositoryProvider = Provider<TransferRepository>(
  (ref) => TransferRepository(ref.watch(appDatabaseProvider)),
);

/// Reads and writes transfers between the user's own accounts.
///
/// A transfer moves money without changing total wealth, so it is never
/// counted as income or spending. Its optional fee does lower wealth: it is
/// saved as a linked expense in the Fees category, taken from the sending
/// account. Every change to a transfer updates that expense in the same SQL
/// transaction, so the two can't get out of sync.
///
/// Adding and editing go through the balance guard: a transfer whose amount
/// plus fee would leave a non-credit sending account below Rp 0 throws
/// `InsufficientBalanceException` and changes nothing.
class TransferRepository {
  TransferRepository(this._db) : _guard = BalanceGuard(_db);

  final AppDatabase _db;
  final BalanceGuard _guard;

  /// The month's transfers, newest first.
  Stream<List<Transfer>> watchMonth(Month month) {
    final query = _db.select(_db.transfers)
      ..where(
        (tr) =>
            tr.occurredAt.isBiggerOrEqualValue(month.start) &
            tr.occurredAt.isSmallerThanValue(month.end),
      )
      ..orderBy([
        (tr) => OrderingTerm.desc(tr.occurredAt),
        (tr) => OrderingTerm.desc(tr.id),
      ]);
    return query.watch();
  }

  Future<Transfer?> getById(int id) => (_db.select(
    _db.transfers,
  )..where((tr) => tr.id.equals(id))).getSingleOrNull();

  /// Saves a transfer (and its fee expense, if [fee] > 0). Returns its id.
  Future<int> add({
    required int amount,
    required int fromAccountId,
    required int toAccountId,
    required DateTime occurredAt,
    int fee = 0,
    String? note,
  }) async {
    _validate(amount, fee, fromAccountId, toAccountId);
    return _guard.run(() async {
      final feeTransactionId = fee > 0
          ? await _insertFee(fee, fromAccountId, occurredAt)
          : null;
      return _db
          .into(_db.transfers)
          .insert(
            TransfersCompanion.insert(
              amount: amount,
              fee: Value(fee),
              fromAccountId: fromAccountId,
              toAccountId: toAccountId,
              feeTransactionId: Value(feeTransactionId),
              occurredAt: occurredAt,
              note: Value(_clean(note)),
            ),
          );
    });
  }

  /// Replaces transfer [id] and adds, updates or removes its fee expense to
  /// match the new [fee].
  Future<void> update(
    int id, {
    required int amount,
    required int fromAccountId,
    required int toAccountId,
    required DateTime occurredAt,
    int fee = 0,
    String? note,
  }) async {
    _validate(amount, fee, fromAccountId, toAccountId);
    return _guard.run(() async {
      final old = await getById(id);
      if (old == null) {
        throw ValidationException('Transfer $id no longer exists.');
      }
      final oldFeeId = old.feeTransactionId;
      var feeTransactionId = oldFeeId;

      if (fee > 0 && oldFeeId != null) {
        // Fee kept or changed: follow the transfer's amount, account, date.
        await (_db.update(
          _db.transactions,
        )..where((t) => t.id.equals(oldFeeId))).write(
          TransactionsCompanion(
            amount: Value(fee),
            accountId: Value(fromAccountId),
            occurredAt: Value(occurredAt),
            updatedAt: Value(DateTime.now()),
          ),
        );
      } else if (fee > 0) {
        feeTransactionId = await _insertFee(fee, fromAccountId, occurredAt);
      }

      await (_db.update(_db.transfers)..where((tr) => tr.id.equals(id))).write(
        TransfersCompanion(
          amount: Value(amount),
          fee: Value(fee),
          fromAccountId: Value(fromAccountId),
          toAccountId: Value(toAccountId),
          feeTransactionId: Value(fee > 0 ? feeTransactionId : null),
          occurredAt: Value(occurredAt),
          note: Value(_clean(note)),
          updatedAt: Value(DateTime.now()),
        ),
      );

      // Fee removed: the transfer no longer points at the expense, so the
      // foreign key now lets us delete it.
      if (fee == 0 && oldFeeId != null) {
        await _deleteTransaction(oldFeeId);
      }
    });
  }

  /// Deletes the transfer and its fee expense.
  Future<void> delete(int id) => _db.transaction(() async {
    final old = await getById(id);
    if (old == null) return;
    await (_db.delete(_db.transfers)..where((tr) => tr.id.equals(id))).go();
    final feeId = old.feeTransactionId;
    if (feeId != null) await _deleteTransaction(feeId);
  });

  Future<int> _insertFee(int fee, int accountId, DateTime occurredAt) async {
    final fees = await (_db.select(
      _db.categories,
    )..where((c) => c.systemKey.equals(CategorySystemKey.fees))).getSingle();
    return _db
        .into(_db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: fee,
            kind: CategoryKind.expense,
            accountId: accountId,
            categoryId: fees.id,
            occurredAt: occurredAt,
            note: const Value('Transfer fee'),
          ),
        );
  }

  Future<void> _deleteTransaction(int id) =>
      (_db.delete(_db.transactions)..where((t) => t.id.equals(id))).go();
}

void _validate(int amount, int fee, int fromAccountId, int toAccountId) {
  if (amount <= 0) {
    throw const ValidationException('Amount must be more than zero.');
  }
  if (fee < 0) {
    throw const ValidationException('Fee can’t be negative.');
  }
  if (fromAccountId == toAccountId) {
    throw const ValidationException('Choose two different accounts.');
  }
}

String? _clean(String? note) {
  final trimmed = note?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}
