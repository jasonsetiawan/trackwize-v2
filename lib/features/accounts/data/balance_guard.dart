import 'package:drift/drift.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';
import 'package:trackwize/features/accounts/domain/balance_rule.dart';

/// Every account with its balance, in display order. Archived accounts only
/// if [includeArchived].
///
/// Balance = opening balance + income − expenses (fees included) + transfers
/// in − transfers out, over all dates, future ones included.
//
// Flutter (drift): a `Selectable` is a query not yet run, like an unexecuted
// SQL statement. `.get()` runs it once and `.watch()` turns it into a live
// stream, so Portfolio and the guard below share one query.
Selectable<AccountBalance> selectBalances(
  AppDatabase db, {
  bool includeArchived = false,
}) {
  // Plain SQL is clearer than drift's Dart query builder for correlated
  // subqueries. `readsFrom` tells drift which tables to watch, so a stream
  // re-runs when any of them changes.
  return db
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
        readsFrom: {db.accounts, db.transactions, db.transfers},
      )
      .map(
        (row) => AccountBalance(
          // Turns the raw SQL row into the generated `Account` class.
          account: db.accounts.map(row.data),
          balance: row.read<int>('balance'),
        ),
      );
}

/// Runs a write and undoes it if it leaves an account below what the
/// balance rule allows (see [balanceChangeAllowed]).
///
/// The check happens inside the same SQL transaction as the write, after
/// it: the balances are read before and after, and a failing account makes
/// the write throw [InsufficientBalanceException], which rolls it back. So
/// the rule holds however the write changes balances (a new expense, an
/// entry moved to another account, a transfer's fee, an opening balance).
class BalanceGuard {
  BalanceGuard(this._db);

  final AppDatabase _db;

  // Flutter (Dart): `<T>` makes this generic over what [write] returns (an
  // id, or nothing), like `fn run<T>(write: impl FnOnce() -> T) -> T` in Rust.
  Future<T> run<T>(Future<T> Function() write) => _db.transaction(() async {
    final before = await _balances();
    final result = await write();
    for (final now in (await _balances()).values) {
      final was = before[now.account.id];
      final previous = was?.balance ?? 0;
      final allowed = balanceChangeAllowed(
        type: now.account.type,
        before: previous,
        after: now.balance,
        typeBefore: was?.account.type,
      );
      if (!allowed) {
        // Flutter (drift): throwing inside `transaction` rolls back every
        // statement in it, like returning `Err` between BEGIN and ROLLBACK.
        throw InsufficientBalanceException(
          BalanceShortfall(
            accountId: now.account.id,
            accountName: now.account.name,
            before: previous,
            after: now.balance,
          ),
        );
      }
    }
    return result;
  });

  Future<Map<int, AccountBalance>> _balances() async => {
    for (final b in await selectBalances(_db, includeArchived: true).get())
      b.account.id: b,
  };
}
