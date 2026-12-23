import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/accounts/data/balance_guard.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(appDatabaseProvider)),
);

/// Reads and writes income and expense transactions.
///
/// A transaction's `kind` always comes from its category, so callers can't
/// file an expense under an income category. Adding and editing go through
/// the balance guard: a save that would leave a non-credit account below
/// Rp 0 throws `InsufficientBalanceException` and changes nothing. Deleting
/// doesn't (the delete sheet warns instead, see `EntryDeleter.shortfalls`).
class TransactionRepository {
  // Flutter (Dart): `: _guard = ...` is an initializer list, run before the
  // body, like a C++ constructor's member initializer list.
  TransactionRepository(this._db) : _guard = BalanceGuard(_db);

  final AppDatabase _db;
  final BalanceGuard _guard;

  /// The month's transactions, newest first.
  Stream<List<Transaction>> watchMonth(Month month) {
    final query = _db.select(_db.transactions)
      ..where(
        (t) =>
            t.occurredAt.isBiggerOrEqualValue(month.start) &
            t.occurredAt.isSmallerThanValue(month.end),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch();
  }

  Future<Transaction?> getById(int id) => (_db.select(
    _db.transactions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  /// The account of the most recently added transaction, or null if there
  /// are none yet. The form starts on it ("remembers the last account").
  Future<int?> lastUsedAccountId() async {
    final latest =
        await (_db.select(_db.transactions)
              ..orderBy([
                (t) => OrderingTerm.desc(t.createdAt),
                (t) => OrderingTerm.desc(t.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    return latest?.accountId;
  }

  /// Whether [id] is the fee expense of a transfer. Such a transaction is
  /// changed only through its transfer (see TransferRepository).
  Future<bool> isTransferFee(int id) async {
    final transfer = await (_db.select(
      _db.transfers,
    )..where((tr) => tr.feeTransactionId.equals(id))).getSingleOrNull();
    return transfer != null;
  }

  /// Saves a new transaction and returns its id.
  //
  // Flutter: `async` makes the function return a Future, and `await` pauses
  // it until another Future completes, without blocking the UI thread (the
  // same model as Python's asyncio or Rust's async/await).
  Future<int> add({
    required int amount,
    required int accountId,
    required int categoryId,
    required DateTime occurredAt,
    String? note,
    TransactionSource source = TransactionSource.manual,
    String? rawPayload,
  }) async {
    _checkAmount(amount);
    return _guard.run(() async {
      final category = await _category(categoryId);
      return _db
          .into(_db.transactions)
          .insert(
            TransactionsCompanion.insert(
              amount: amount,
              kind: category.kind,
              accountId: accountId,
              categoryId: categoryId,
              occurredAt: occurredAt,
              note: Value(_clean(note)),
              source: Value(source),
              rawPayload: Value(rawPayload),
            ),
          );
    });
  }

  /// Replaces the editable fields of transaction [id]. Its source and raw
  /// payload stay as they were captured.
  Future<void> update(
    int id, {
    required int amount,
    required int accountId,
    required int categoryId,
    required DateTime occurredAt,
    String? note,
  }) async {
    _checkAmount(amount);
    // Flutter (drift): the guard runs the callback as one SQL transaction:
    // either every statement in it commits, or none does.
    await _guard.run(() async {
      await _checkNotTransferFee(id);
      final category = await _category(categoryId);
      final changed =
          await (_db.update(
            _db.transactions,
          )..where((t) => t.id.equals(id))).write(
            TransactionsCompanion(
              amount: Value(amount),
              kind: Value(category.kind),
              accountId: Value(accountId),
              categoryId: Value(categoryId),
              occurredAt: Value(occurredAt),
              note: Value(_clean(note)),
              updatedAt: Value(DateTime.now()),
            ),
          );
      if (changed == 0) {
        throw ValidationException('Transaction $id no longer exists.');
      }
    });
  }

  Future<void> delete(int id) => _db.transaction(() async {
    await _checkNotTransferFee(id);
    await (_db.delete(_db.transactions)..where((t) => t.id.equals(id))).go();
  });

  Future<Category> _category(int id) async {
    final category = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    if (category == null) {
      throw const ValidationException('Choose a category.');
    }
    return category;
  }

  Future<void> _checkNotTransferFee(int id) async {
    if (await isTransferFee(id)) {
      throw const ValidationException(
        'This is a transfer fee. Edit the transfer instead.',
      );
    }
  }
}

void _checkAmount(int amount) {
  if (amount <= 0) {
    throw const ValidationException('Amount must be more than zero.');
  }
}

/// Blank notes are stored as null.
String? _clean(String? note) {
  final trimmed = note?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}
