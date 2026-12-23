import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';
import 'package:trackwize/features/accounts/domain/account_form.dart';
import 'package:trackwize/features/accounts/domain/balance_rule.dart';

Account _account(
  String name,
  AccountType type, {
  int id = 0,
  String? iconKey,
  int? colorValue,
  bool archived = false,
}) => Account(
  id: id,
  name: name,
  type: type,
  openingBalance: 0,
  sortOrder: id,
  isArchived: archived,
  createdAt: DateTime(2026),
  iconKey: iconKey ?? type.defaultIconKey,
  colorValue: colorValue ?? type.defaultColorValue,
);

AccountBalance _balance(String name, AccountType type, int balance) =>
    AccountBalance(account: _account(name, type), balance: balance);

void main() {
  group('the money field', () {
    test('a credit card\'s amount owed is stored negative', () {
      expect(openingBalanceFor(AccountType.credit, 1200000), -1200000);
      expect(openingBalanceFor(AccountType.bank, 1200000), 1200000);
      expect(openingFieldAmount(-1200000), 1200000);
      expect(openingFieldAmount(4000000), 4000000);
    });

    test('label and help follow the type', () {
      final card = openingFieldText(AccountType.credit, 1200000);
      expect(card.label, 'Amount owed');
      expect(card.help, contains('It shows as -Rp 1.200.000'));
      expect(openingFieldText(AccountType.cash, 0).label, 'Opening balance');
      expect(openingFieldText(AccountType.receivable, 0).label, 'Owed to you');
      // What's owed to you is stored as it's typed: positive.
      expect(openingBalanceFor(AccountType.receivable, 500000), 500000);
    });
  });

  group('AccountLook', () {
    test('a new account follows its type until a pick by hand', () {
      var look = AccountLook.forType(AccountType.cash);
      look = look.withType(AccountType.credit);
      expect((look.iconKey, look.colorValue), ('credit_card', 0xFFEF6C00));

      look = look.withIcon('star').withType(AccountType.bank);
      // The icon was picked, so only the colour follows.
      expect((look.iconKey, look.colorValue), ('star', 0xFF1565C0));

      look = look.withColor(0xFF455A64).withType(AccountType.ewallet);
      expect((look.iconKey, look.colorValue), ('star', 0xFF455A64));
    });

    test('a saved account follows only where it kept the defaults', () {
      final custom = AccountLook.of(
        _account('Jago', AccountType.bank, iconKey: 'savings'),
      ).withType(AccountType.cash);
      expect(custom.iconKey, 'savings');
      expect(custom.colorValue, AccountType.cash.defaultColorValue);
    });
  });

  test('a name is required', () {
    expect(validateAccountName('  '), 'Enter a name.');
    expect(validateAccountName('BCA'), isNull);
  });

  test('the archive sheet says what is still in the account', () {
    expect(
      archiveSummary(_balance('BCA', AccountType.bank, 5428500)).body,
      startsWith('BCA still holds Rp 5.428.500. Archived accounts don’t count'),
    );
    final empty = archiveSummary(_balance('Jago', AccountType.bank, 0));
    expect(empty.title, 'Archive Jago?');
    expect(empty.body, startsWith('Its entries stay'));
    expect(
      archiveSummary(_balance('Card', AccountType.credit, -2000)).body,
      startsWith('Card still shows -Rp 2.000.'),
    );
  });

  test('unlocking the starting amount names it and the balance now', () {
    final cash = openingUnlockSummary(_balance('Cash', AccountType.cash, 1000));
    expect(cash.title, 'Change the opening balance?');
    expect(
      cash.body,
      'Cash shows Rp 1.000 now. Changing the opening balance moves that, '
      'and every balance since, by the same amount. Your entries stay as '
      'they are.',
    );
    expect(
      openingUnlockSummary(_balance('Card', AccountType.credit, -2000)).title,
      'Change the amount owed?',
    );
    expect(
      openingUnlockSummary(_balance('Budi', AccountType.receivable, 5)).title,
      'Change the amount owed to you?',
    );
  });

  test('Portfolio says what is owed on credit cards', () {
    final bca = _balance('BCA', AccountType.bank, 5000000);
    final card = _balance('BCA Card', AccountType.credit, -2350000);
    final paid = _balance('Jenius', AccountType.credit, 0);
    expect(owedLine([bca, paid]), isNull);
    expect(owedLine([bca, card, paid]), 'After Rp 2.350.000 owed on BCA Card');
    expect(
      owedLine([card, _balance('Mega', AccountType.credit, -150000)]),
      'After Rp 2.500.000 owed on 2 credit cards',
    );
  });

  test('Settings counts active and archived accounts', () {
    expect(
      accountsSummary([
        _account('Cash', AccountType.cash),
        _account('BCA', AccountType.bank),
      ]),
      '2 active',
    );
    expect(
      accountsSummary([
        _account('Cash', AccountType.cash),
        _account('Jago', AccountType.bank, archived: true),
      ]),
      '1 active · 1 archived',
    );
  });

  group('blocked-save texts', () {
    const short = BalanceShortfall(
      accountId: 1,
      accountName: 'Cash',
      before: 257000,
      after: -43000,
    );

    test('the snack bar says what the account can cover', () {
      expect(
        shortfallHint(short, spent: 300000),
        'Cash only has Rp 257.000. Lower the amount or pick another account.',
      );
      // An edit's old amount goes back first: 100.000 raised to 400.000.
      const edited = BalanceShortfall(
        accountId: 1,
        accountName: 'Cash',
        before: 157000,
        after: -143000,
      );
      expect(shortfallHint(edited, spent: 400000), contains('Rp 257.000'));
    });

    test('an account with nothing left gets another hint', () {
      const empty = BalanceShortfall(
        accountId: 1,
        accountName: 'Cash',
        before: -50000,
        after: -50001,
      );
      expect(
        shortfallHint(empty, spent: 1),
        'Cash has nothing left to spend. Pick another account.',
      );
    });

    test('the delete warning line', () {
      expect(shortfallWarning(short), 'Cash would go to -Rp 43.000');
    });
  });
}
