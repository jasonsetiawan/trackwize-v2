import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';

AccountBalance _balance(String name, int balance, {int id = 0}) =>
    AccountBalance(
      account: Account(
        id: id,
        name: name,
        type: AccountType.bank,
        openingBalance: 0,
        sortOrder: id,
        isArchived: false,
        createdAt: DateTime(2026),
        iconKey: AccountType.bank.defaultIconKey,
        colorValue: AccountType.bank.defaultColorValue,
      ),
      balance: balance,
    );

/// "Name percent" pairs, in the order returned.
List<String> _labels(List<BalanceShare> shares) => [
  for (final s in shares) '${s.item.account.name} ${formatSharePercent(s)}',
];

void main() {
  group('balanceShares', () {
    test('largest first, percents of the total', () {
      final shares = balanceShares([
        _balance('Cash', 257000, id: 1),
        _balance('BCA', 5428500, id: 2),
      ]);
      expect(_labels(shares), ['BCA 95%', 'Cash 5%']);
      expect(shares.first.fraction, closeTo(5428500 / 5685500, 1e-9));
    });

    test('percents always add up to 100', () {
      // A third each: 33.3% rounds down to 33 three times, so one slice
      // gets the leftover point.
      final shares = balanceShares([
        _balance('A', 100, id: 1),
        _balance('B', 100, id: 2),
        _balance('C', 100, id: 3),
      ]);
      expect(_labels(shares), ['A 34%', 'B 33%', 'C 33%']);
    });

    test('equal balances keep their order', () {
      final shares = balanceShares([
        _balance('Second', 50, id: 2),
        _balance('First', 50, id: 1),
      ]);
      expect(_labels(shares), ['Second 50%', 'First 50%']);
    });

    test('empty and overdrawn accounts get no slice', () {
      final shares = balanceShares([
        _balance('Cash', 200000, id: 1),
        _balance('BCA', 0, id: 2),
        _balance('Card', -50000, id: 3),
      ]);
      expect(_labels(shares), ['Cash 100%']);
    });

    test('a tiny slice reads <1%', () {
      final shares = balanceShares([
        _balance('BCA', 10000000, id: 1),
        _balance('Cash', 1000, id: 2),
      ]);
      expect(_labels(shares), ['BCA 100%', 'Cash <1%']);
    });

    test('nothing to split when no account holds money', () {
      expect(balanceShares([]), isEmpty);
      expect(
        balanceShares([_balance('Cash', 0), _balance('Card', -5, id: 1)]),
        isEmpty,
      );
    });
  });

  test('account type labels', () {
    expect(AccountType.cash.label, 'Cash');
    expect(AccountType.bank.label, 'Bank');
    expect(AccountType.ewallet.label, 'E-wallet');
    expect(AccountType.credit.label, 'Credit card');
    expect(AccountType.receivable.label, 'Receivable');
  });

  test('totalBalance sums every account, overdrawn included', () {
    expect(totalBalance([_balance('A', 300), _balance('B', -100, id: 1)]), 200);
  });
}
