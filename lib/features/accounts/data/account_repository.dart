import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(appDatabaseProvider)),
);

/// Reads and writes accounts (cash, bank, e-wallet) and their balances.
class AccountRepository {
  AccountRepository(this._db);

  final AppDatabase _db;

  // Flutter (drift): `select(table)..where(...)` builds a query. `..` is the
  // cascade operator: it calls `where` on the query and evaluates to the
  // query itself, like a builder that returns `&mut Self` in Rust.
  //
  // `.get()` runs it once and returns a `Future` (like a Rust future or a
  // Python coroutine: a value that arrives later, read with `await`).
  // `.watch()` returns a `Stream` that emits a fresh result every time the
  // table changes, which is how screens stay up to date without polling.

  /// Accounts in display order. Archived ones only if [includeArchived].
  Stream<List<Account>> watchAll({bool includeArchived = false}) =>
      _all(includeArchived).watch();

  /// The same list as [watchAll], read once.
  Future<List<Account>> getAll({bool includeArchived = false}) =>
      _all(includeArchived).get();

  SimpleSelectStatement<$AccountsTable, Account> _all(bool includeArchived) {
    final query = _db.select(_db.accounts)
      ..orderBy([(a) => OrderingTerm(expression: a.sortOrder)]);
    if (!includeArchived) {
      query.where((a) => a.isArchived.equals(false));
    }
    return query;
  }

  Future<Account?> getById(int id) => (_db.select(
    _db.accounts,
  )..where((a) => a.id.equals(id))).getSingleOrNull();

  /// Creates an account and returns its id.
  Future<int> add({
    required String name,
    required AccountType type,
    int openingBalance = 0,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Account name is required.');
    }
    final existing = await (_db.select(
      _db.accounts,
    )..where((a) => a.name.equals(trimmed))).getSingleOrNull();
    if (existing != null) {
      throw ValidationException('An account named "$trimmed" already exists.');
    }
    // Put the new account last.
    final maxOrder = _db.accounts.sortOrder.max();
    final row = await (_db.selectOnly(
      _db.accounts,
    )..addColumns([maxOrder])).getSingle();
    return _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            name: trimmed,
            type: type,
            openingBalance: Value(openingBalance),
            sortOrder: Value((row.read(maxOrder) ?? -1) + 1),
            iconKey: Value(type.defaultIconKey),
            colorValue: Value(type.defaultColorValue),
          ),
        );
  }

  /// Hides an account from pickers. Accounts are never deleted, because
  /// their transactions must stay in the history.
  Future<void> setArchived(int id, {required bool archived}) =>
      (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(isArchived: Value(archived)),
      );

  /// Every account with its current balance, updated live.
  Stream<List<AccountBalance>> watchBalances({bool includeArchived = false}) {
    // Plain SQL is clearer than drift's Dart query builder for correlated
    // subqueries. `readsFrom` tells drift which tables to watch, so the
    // stream re-runs when any of them changes.
    return _db
        .customSelect(
          '''
SELECT a.*,
  a.opening_balance
  + COALESCE((SELECT SUM(CASE WHEN t.kind = 'income' THEN t.amount
                              ELSE -t.amount END)
              FROM transactions t WHERE t.account_id = a.id), 0)
  + COALESCE((SELECT SUM(tr.amount) FROM transfers tr
              WHERE tr.to_account_id = a.id), 0)
  - COALESCE((SELECT SUM(tr.amount) FROM transfers tr
              WHERE tr.from_account_id = a.id), 0)
  AS balance
FROM accounts a
WHERE ?1 OR a.is_archived = 0
ORDER BY a.sort_order, a.id
''',
          variables: [Variable.withBool(includeArchived)],
          readsFrom: {_db.accounts, _db.transactions, _db.transfers},
        )
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              AccountBalance(
                // Turns the raw SQL row into the generated `Account` class.
                account: _db.accounts.map(row.data),
                balance: row.read<int>('balance'),
              ),
          ],
        );
  }
}
