import 'package:trackwize/core/db/app_database.dart';

/// An account with its current balance in rupiah.
///
/// Balance = opening balance + income − expenses (including transfer fees)
/// + transfers in − transfers out.
class AccountBalance {
  const AccountBalance({required this.account, required this.balance});

  final Account account;
  final int balance;
}

/// Total wealth: the sum of all balances in [balances].
int totalBalance(Iterable<AccountBalance> balances) =>
    balances.fold(0, (sum, b) => sum + b.balance);
