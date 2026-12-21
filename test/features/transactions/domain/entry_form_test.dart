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
}
