import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/enums.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';

void main() {
  group('validateEntry', () {
    test('a complete expense passes', () {
      final errors = validateEntry(
        mode: EntryMode.expense,
        amount: 25000,
        categoryId: 1,
        accountId: 1,
      );
      expect(errors.isEmpty, isTrue);
    });

    test('an empty expense needs an amount and a category', () {
      final errors = validateEntry(
        mode: EntryMode.expense,
        amount: 0,
        accountId: 1,
      );
      expect(errors.amount, 'Enter an amount above 0');
      expect(errors.category, 'Pick a category');
      expect(errors.accounts, isNull);
    });

    test('a transfer needs no category, but two different accounts', () {
      expect(
        validateEntry(
          mode: EntryMode.transfer,
          amount: 500000,
          fromAccountId: 1,
          toAccountId: 2,
        ).isEmpty,
        isTrue,
      );
      expect(
        validateEntry(
          mode: EntryMode.transfer,
          amount: 500000,
          fromAccountId: 2,
          toAccountId: 2,
        ).accounts,
        'Pick two different accounts',
      );
      expect(
        validateEntry(
          mode: EntryMode.transfer,
          amount: 1,
          fromAccountId: 2,
        ).accounts,
        'Pick both accounts',
      );
    });
  });

  group('pickTransferAccount', () {
    test('a different account just takes that side', () {
      expect(pickTransferAccount(from: 1, to: 2, picked: 3, forFrom: true), (
        from: 3,
        to: 2,
      ));
      expect(pickTransferAccount(from: 1, to: 2, picked: 3, forFrom: false), (
        from: 1,
        to: 3,
      ));
    });

    test("the other side's account swaps the two", () {
      // From Cash (1), To BCA (2); To = Cash gives BCA → Cash.
      expect(pickTransferAccount(from: 1, to: 2, picked: 1, forFrom: false), (
        from: 2,
        to: 1,
      ));
      expect(pickTransferAccount(from: 1, to: 2, picked: 2, forFrom: true), (
        from: 2,
        to: 1,
      ));
    });

    test('picking the same side again changes nothing', () {
      expect(pickTransferAccount(from: 1, to: 2, picked: 1, forFrom: true), (
        from: 1,
        to: 2,
      ));
    });

    test('an empty side stays empty when the other is swapped into it', () {
      expect(pickTransferAccount(from: null, to: 2, picked: 2, forFrom: true), (
        from: 2,
        to: null,
      ));
    });
  });

  group('EntryErrors.summary', () {
    test('one problem is its own message', () {
      expect(
        const EntryErrors(category: 'Pick a category').summary,
        'Pick a category',
      );
    });

    test('two are joined with "and", top to bottom', () {
      expect(
        const EntryErrors(
          category: 'Pick a category',
          amount: 'Enter an amount above 0',
        ).summary,
        'Enter an amount above 0 and pick a category',
      );
    });

    test('three are listed with commas', () {
      expect(
        const EntryErrors(
          amount: 'Enter an amount above 0',
          category: 'Pick a category',
          accounts: 'Pick an account',
        ).summary,
        'Enter an amount above 0, pick a category and pick an account',
      );
    });

    test('no problems give an empty sentence', () {
      expect(EntryErrors.none.summary, '');
    });
  });

  group('EntryRef', () {
    test('parses its own address', () {
      expect(
        EntryRef.tryParse('transaction', '42'),
        const EntryRef.transaction(42),
      );
      expect(EntryRef.tryParse('transfer', '7'), const EntryRef.transfer(7));
    });

    test('rejects anything else', () {
      expect(EntryRef.tryParse('budget', '1'), isNull);
      expect(EntryRef.tryParse('transfer', 'x'), isNull);
      expect(EntryRef.tryParse(null, null), isNull);
    });
  });

  test('modes map to category kinds', () {
    expect(EntryMode.expense.categoryKind, CategoryKind.expense);
    expect(EntryMode.transfer.categoryKind, isNull);
    expect(EntryMode.of(CategoryKind.income), EntryMode.income);
  });

  group('deleteSummary', () {
    final today = DateTime(2026, 12, 20, 9);

    test('an expense names itself, its amount, account and date', () {
      final s = deleteSummary(
        mode: EntryMode.expense,
        amount: 25000,
        note: 'Lunch at Warteg Bahari',
        occurredAt: DateTime(2026, 12, 20, 12),
        today: today,
        categoryName: 'Food & Drinks',
        accountName: 'Cash',
      );
      expect(s.title, 'Delete this expense?');
      expect(
        s.body,
        'Lunch at Warteg Bahari, Rp 25.000 from Cash on 20 Dec. '
        "This can't be undone.",
      );
    });

    test('income without a description uses its category, "into"', () {
      final s = deleteSummary(
        mode: EntryMode.income,
        amount: 8500000,
        note: '',
        occurredAt: DateTime(2025, 12, 1),
        today: today,
        categoryName: 'Salary',
        accountName: 'BCA',
      );
      expect(s.title, 'Delete this income?');
      expect(
        s.body,
        "Salary, Rp 8.500.000 into BCA on 1 Dec 2025. This can't be undone.",
      );
    });

    test('a transfer mentions its fee going too', () {
      final s = deleteSummary(
        mode: EntryMode.transfer,
        amount: 500000,
        note: 'ATM withdrawal',
        occurredAt: DateTime(2026, 12, 19),
        today: today,
        fromName: 'BCA',
        toName: 'Cash',
        fee: 2500,
      );
      expect(s.title, 'Delete this transfer?');
      expect(
        s.body,
        'ATM withdrawal, Rp 500.000 from BCA to Cash on 19 Dec. '
        "Its Rp 2.500 fee is deleted too. This can't be undone.",
      );
    });
  });
}
