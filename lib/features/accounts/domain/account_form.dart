import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';

// The account form's rules in plain Dart, so they can be unit-tested
// without a screen.

/// The amount the form's money field shows for a stored opening balance:
/// a credit card's is what's owed, typed as a positive number.
int openingFieldAmount(int openingBalance) => openingBalance.abs();

/// The opening balance to store for [fieldAmount] typed in the form. For a
/// credit card it's what's owed, so it's stored negative.
int openingBalanceFor(AccountType type, int fieldAmount) =>
    type.mayGoNegative ? -fieldAmount : fieldAmount;

/// The money field's label and the help text under it.
({String label, String help}) openingFieldText(AccountType type, int amount) =>
    type.mayGoNegative
    ? (
        label: 'Amount owed',
        help:
            'What you owe on the card today. It shows as '
            '${formatRupiah(-amount)} and lowers your total. Pay the bill '
            'with a transfer from your bank.',
      )
    : (
        label: 'Opening balance',
        help:
            'What the account held when you started tracking. It can’t be '
            'below Rp 0; only a credit card can.',
      );

/// The icon and colour the form shows, and whether each still follows the
/// type (D21: a new account takes its type's; the owner may pick others).
class AccountLook {
  const AccountLook({
    required this.iconKey,
    required this.colorValue,
    required this.followIcon,
    required this.followColor,
  });

  /// A new account: its type's icon and colour, following the type.
  factory AccountLook.forType(AccountType type) => AccountLook(
    iconKey: type.defaultIconKey,
    colorValue: type.defaultColorValue,
    followIcon: true,
    followColor: true,
  );

  /// A saved account: each of its icon and colour follows the type only if
  /// it is still the type's default (it was never picked by hand).
  factory AccountLook.of(Account account) => AccountLook(
    iconKey: account.iconKey,
    colorValue: account.colorValue,
    followIcon: account.iconKey == account.type.defaultIconKey,
    followColor: account.colorValue == account.type.defaultColorValue,
  );

  final String iconKey;
  final int colorValue;
  final bool followIcon;
  final bool followColor;

  /// After the type changes: what still follows the type takes its default.
  AccountLook withType(AccountType type) => AccountLook(
    iconKey: followIcon ? type.defaultIconKey : iconKey,
    colorValue: followColor ? type.defaultColorValue : colorValue,
    followIcon: followIcon,
    followColor: followColor,
  );

  /// Picked by hand: it stops following the type.
  AccountLook withIcon(String key) => AccountLook(
    iconKey: key,
    colorValue: colorValue,
    followIcon: false,
    followColor: followColor,
  );

  AccountLook withColor(int value) => AccountLook(
    iconKey: iconKey,
    colorValue: value,
    followIcon: followIcon,
    followColor: false,
  );
}

/// The message under the Name field, or null if the name is fine.
String? validateAccountName(String name) =>
    name.trim().isEmpty ? 'Enter a name.' : null;

/// The archive confirmation's title and text for [item].
({String title, String body}) archiveSummary(AccountBalance item) {
  final name = item.account.name;
  const rest =
      'Its entries stay, and you can restore it in Settings › Accounts.';
  final body = switch (item.balance) {
    0 => rest,
    > 0 =>
      '$name still holds ${formatRupiah(item.balance)}. Archived accounts '
          'don’t count in your total. $rest',
    _ =>
      '$name still shows ${formatRupiah(item.balance)}. Archived accounts '
          'don’t count in your total. $rest',
  };
  return (title: 'Archive $name?', body: body);
}

/// The line under Portfolio's total when credit cards are owed: "After
/// Rp 2.350.000 owed on BCA Card", or "… on 2 credit cards". Null when
/// nothing is owed.
String? owedLine(Iterable<AccountBalance> balances) {
  final owing = [
    for (final b in balances)
      if (b.account.type.mayGoNegative && b.balance < 0) b,
  ];
  if (owing.isEmpty) return null;
  final owed = -totalBalance(owing);
  final where = owing.length == 1
      ? owing.single.account.name
      : '${owing.length} credit cards';
  return 'After ${formatRupiah(owed)} owed on $where';
}

/// Settings' Accounts row: "4 active · 1 archived", or "2 active".
String accountsSummary(Iterable<Account> accounts) {
  final archived = accounts.where((a) => a.isArchived).length;
  final active = accounts.length - archived;
  return archived == 0
      ? '$active active'
      : '$active active · $archived archived';
}
