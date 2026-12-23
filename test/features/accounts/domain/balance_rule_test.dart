import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/domain/balance_rule.dart';

void main() {
  group('balanceChangeAllowed', () {
    bool allowed(
      AccountType type,
      int before,
      int after, {
      AccountType? typeBefore,
    }) => balanceChangeAllowed(
      type: type,
      before: before,
      after: after,
      typeBefore: typeBefore,
    );

    test('any account may end at Rp 0 or above', () {
      for (final type in AccountType.values) {
        expect(allowed(type, 50000, 0), isTrue, reason: type.name);
        expect(allowed(type, -50000, 10), isTrue, reason: type.name);
      }
    });

    test('a non-credit account may not go below Rp 0', () {
      for (final type in [
        AccountType.cash,
        AccountType.bank,
        AccountType.ewallet,
        AccountType.receivable,
      ]) {
        expect(allowed(type, 257000, -43000), isFalse, reason: type.name);
        expect(allowed(type, 0, -1), isFalse, reason: type.name);
      }
    });

    test('an account already below Rp 0 may improve or stay, not worsen', () {
      expect(allowed(AccountType.cash, -50000, -20000), isTrue);
      expect(allowed(AccountType.cash, -50000, -50000), isTrue);
      expect(allowed(AccountType.cash, -50000, -50001), isFalse);
    });

    test('a credit card may go as low as it likes', () {
      expect(allowed(AccountType.credit, 0, -2350000), isTrue);
      expect(allowed(AccountType.credit, -2350000, -9000000), isTrue);
    });

    test('a card that becomes another type must reach Rp 0', () {
      const card = AccountType.credit;
      expect(allowed(AccountType.bank, -100, -100, typeBefore: card), isFalse);
      expect(allowed(AccountType.bank, -100, 0, typeBefore: card), isTrue);
    });
  });

  test('the blocked-save message names the account and the result', () {
    final e = InsufficientBalanceException(
      const BalanceShortfall(
        accountId: 1,
        accountName: 'Cash',
        before: 257000,
        after: -43000,
      ),
    );
    expect(e.message, 'Not enough in Cash: this would leave -Rp 43.000.');
  });
}
