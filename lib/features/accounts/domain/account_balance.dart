import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/formatting/percent.dart';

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

/// One account's slice of the Portfolio share bar.
///
/// [fraction] sizes the slice (0–1); [percent] is the whole-number label.
typedef BalanceShare = ({AccountBalance item, double fraction, int percent});

/// How the money is spread over the accounts, largest first, for the share
/// bar on Portfolio.
///
/// Only accounts holding money (balance > 0) get a slice: an empty or
/// overdrawn account has no share of what you own. The percents add up to
/// exactly 100 (largest remainder rounding), so "BCA 95% · Cash 5%" never
/// reads as 99% or 101%. Returns an empty list when no account holds money.
List<BalanceShare> balanceShares(Iterable<AccountBalance> balances) {
  // Percents add up to exactly 100 (D26, see `wholePercents`).
  // Flutter (Dart): `..sort` is a cascade: it sorts the new list and the
  // expression still evaluates to the list, like Rust's `{ v.sort(); v }`.
  // Dart's sort isn't stable, so ties fall back to the original order.
  final indexed =
      [
        for (final (i, b) in balances.indexed)
          if (b.balance > 0) (i: i, b: b),
      ]..sort((x, y) {
        final byBalance = y.b.balance.compareTo(x.b.balance);
        return byBalance != 0 ? byBalance : x.i.compareTo(y.i);
      });
  final positive = [for (final e in indexed) e.b];
  final total = totalBalance(positive);
  if (total == 0) return const [];

  final percents = wholePercents([for (final b in positive) b.balance]);

  return [
    for (var i = 0; i < positive.length; i++)
      (
        item: positive[i],
        fraction: positive[i].balance / total,
        percent: percents[i],
      ),
  ];
}

/// "95%", or "<1%" for a slice too small to round up to 1.
String formatSharePercent(BalanceShare share) => formatPercent(share.percent);

/// The account type as shown under an account's name: "Cash", "Bank",
/// "E-wallet", "Credit card", "Receivable".
//
// Flutter (Dart): an extension adds members to a type you don't own, like a
// Rust trait implemented for a foreign type. The enum stays a plain database
// type; the wording lives here, next to the screens that show it.
extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
    AccountType.cash => 'Cash',
    AccountType.bank => 'Bank',
    AccountType.ewallet => 'E-wallet',
    AccountType.credit => 'Credit card',
    AccountType.receivable => 'Receivable',
  };
}
