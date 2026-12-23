import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/formatting/money.dart';

/// Whether an account may end with balance [after] when a change starts
/// from [before].
///
/// The rule (M5a): only a credit card may go below Rp 0. An account that is
/// already below Rp 0 (possible before M5a) may still change, as long as the
/// change doesn't make it lower. An account that stops being a credit card
/// ([typeBefore] is credit) gets no such allowance: it must reach Rp 0.
bool balanceChangeAllowed({
  required AccountType type,
  required int before,
  required int after,
  AccountType? typeBefore,
}) {
  if (type.mayGoNegative || after >= 0) return true;
  final floor = (typeBefore ?? type).mayGoNegative ? 0 : before;
  return after >= floor;
}

/// An account a change would push below Rp 0, and where it would end up.
class BalanceShortfall {
  const BalanceShortfall({
    required this.accountId,
    required this.accountName,
    required this.before,
    required this.after,
  });

  final int accountId;
  final String accountName;

  /// The balance before the change.
  final int before;

  /// The balance the change would leave (below Rp 0).
  final int after;

  @override
  bool operator ==(Object other) =>
      other is BalanceShortfall &&
      other.accountId == accountId &&
      other.accountName == accountName &&
      other.before == before &&
      other.after == after;

  @override
  int get hashCode => Object.hash(accountId, accountName, before, after);

  @override
  String toString() => 'BalanceShortfall($accountName: $before → $after)';
}

/// A save blocked by [balanceChangeAllowed]. Its message follows D24:
/// "Not enough in Cash: this would leave -Rp 25.000."
class InsufficientBalanceException extends ValidationException {
  InsufficientBalanceException(this.shortfall)
    : super(
        'Not enough in ${shortfall.accountName}: this would leave '
        '${formatRupiah(shortfall.after)}.',
      );

  final BalanceShortfall shortfall;
}
