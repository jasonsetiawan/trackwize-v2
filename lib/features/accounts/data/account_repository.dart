import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/features/accounts/data/balance_guard.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(appDatabaseProvider)),
);

/// Reads and writes accounts (cash, bank, e-wallet, credit card) and their
/// balances. Accounts are archived, never deleted (D18).
class AccountRepository {
  AccountRepository(this._db) : _guard = BalanceGuard(_db);

  final AppDatabase _db;
  final BalanceGuard _guard;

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
      ..orderBy([
        (a) => OrderingTerm(expression: a.sortOrder),
        (a) => OrderingTerm(expression: a.id),
      ]);
    if (!includeArchived) {
      query.where((a) => a.isArchived.equals(false));
    }
    return query;
  }

  Future<Account?> getById(int id) => (_db.select(
    _db.accounts,
  )..where((a) => a.id.equals(id))).getSingleOrNull();

  /// Creates an account, last in the order, and returns its id. Its icon
  /// and colour default to its type's (D21).
  ///
  /// For a credit card, [openingBalance] is what's owed, as a negative
  /// number; any other type's can't be below Rp 0.
  Future<int> add({
    required String name,
    required AccountType type,
    int openingBalance = 0,
    String? iconKey,
    int? colorValue,
  }) async {
    final trimmed = await _checkName(name);
    _checkOpeningBalance(type, openingBalance);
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
            iconKey: Value(iconKey ?? type.defaultIconKey),
            colorValue: Value(colorValue ?? type.defaultColorValue),
          ),
        );
  }

  /// Replaces account [id]'s editable fields.
  ///
  /// Throws `InsufficientBalanceException` (and changes nothing) when the
  /// new type or opening balance would leave the account below what the
  /// balance rule allows: lowering a bank's opening balance past what was
  /// spent from it, or turning a card that's still owed into a bank.
  Future<void> update(
    int id, {
    required String name,
    required AccountType type,
    required int openingBalance,
    required String iconKey,
    required int colorValue,
  }) async {
    final trimmed = await _checkName(name, exceptId: id);
    _checkOpeningBalance(type, openingBalance);
    await _guard.run(() async {
      final changed =
          await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
            AccountsCompanion(
              name: Value(trimmed),
              type: Value(type),
              openingBalance: Value(openingBalance),
              iconKey: Value(iconKey),
              colorValue: Value(colorValue),
            ),
          );
      if (changed == 0) {
        throw ValidationException('Account $id no longer exists.');
      }
    });
  }

  /// Saves a new display order: [ids] from first to last. Accounts not in
  /// [ids] (such as archived ones) keep their place after them.
  Future<void> reorder(List<int> ids) => _db.transaction(() async {
    for (final (index, id) in ids.indexed) {
      await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(sortOrder: Value(index)),
      );
    }
  });

  /// Archives or restores an account. Archived accounts leave the pickers,
  /// Portfolio and the total; their entries keep showing their name. They
  /// can be archived at any balance, but the last active account can't be.
  Future<void> setArchived(int id, {required bool archived}) => _db.transaction(
    () async {
      if (archived) {
        final others =
            await (_db.select(_db.accounts)..where(
                  (a) => a.isArchived.equals(false) & a.id.equals(id).not(),
                ))
                .get();
        if (others.isEmpty) {
          throw const ValidationException('Keep at least one active account.');
        }
      }
      await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(isArchived: Value(archived)),
      );
    },
  );

  /// Every account with its current balance, updated live.
  Stream<List<AccountBalance>> watchBalances({bool includeArchived = false}) =>
      selectBalances(_db, includeArchived: includeArchived).watch();

  /// The trimmed [name], if it's not blank and no other account has it.
  Future<String> _checkName(String name, {int? exceptId}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Account name is required.');
    }
    final existing = await (_db.select(
      _db.accounts,
    )..where((a) => a.name.equals(trimmed))).getSingleOrNull();
    if (existing != null && existing.id != exceptId) {
      throw ValidationException('An account named "$trimmed" already exists.');
    }
    return trimmed;
  }
}

void _checkOpeningBalance(AccountType type, int openingBalance) {
  if (!type.mayGoNegative && openingBalance < 0) {
    throw const ValidationException('Opening balance can’t be below Rp 0.');
  }
}
