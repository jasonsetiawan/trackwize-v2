import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';

// Flutter (Riverpod): a StreamProvider listens to a Stream (here a live
// database query) and exposes its latest value as an `AsyncValue`: loading,
// data or error. A widget that `ref.watch`es it rebuilds on every new value,
// so screens update by themselves when the data changes.

/// Every visible account with its current balance (Portfolio).
final accountBalancesProvider = StreamProvider<List<AccountBalance>>(
  (ref) => ref.watch(accountRepositoryProvider).watchBalances(),
);

/// Every account with its balance, archived included (Settings › Accounts
/// and the account form).
final allAccountBalancesProvider = StreamProvider<List<AccountBalance>>(
  (ref) =>
      ref.watch(accountRepositoryProvider).watchBalances(includeArchived: true),
);

/// Accounts you can pick in the form: not archived, in display order.
final activeAccountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(),
);

/// Every account, archived included, so old entries can still show the
/// account they used.
final allAccountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(includeArchived: true),
);
