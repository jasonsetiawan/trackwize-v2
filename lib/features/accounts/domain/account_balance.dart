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

  // Whole percents, rounded down, then the points left over go to the
  // slices that lost the most to rounding.
  final exact = [for (final b in positive) b.balance * 100 / total];
  final percents = [for (final x in exact) x.floor()];
  final leftover = 100 - percents.fold<int>(0, (sum, p) => sum + p);
  final byRemainder = [for (var i = 0; i < exact.length; i++) i]
    ..sort((a, b) {
      final diff = (exact[b] - percents[b]).compareTo(exact[a] - percents[a]);
      return diff != 0 ? diff : a.compareTo(b);
    });
  for (final i in byRemainder.take(leftover)) {
    percents[i]++;
  }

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
String formatSharePercent(BalanceShare share) =>
    share.percent == 0 ? '<1%' : '${share.percent}%';

/// The account type as shown under an account's name: "Cash", "Bank",
/// "E-wallet".
//
// Flutter (Dart): an extension adds members to a type you don't own, like a
// Rust trait implemented for a foreign type. The enum stays a plain database
// type; the wording lives here, next to the screens that show it.
extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
    AccountType.cash => 'Cash',
    AccountType.bank => 'Bank',
    AccountType.ewallet => 'E-wallet',
  };
}
