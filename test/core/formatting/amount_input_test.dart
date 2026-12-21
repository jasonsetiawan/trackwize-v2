import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/formatting/amount_input.dart';

void main() {
  final formatter = AmountInputFormatter();

  /// Applies an edit: the field held [old] and now holds [typed], with the
  /// cursor at [cursor] (default: the end).
  TextEditingValue edit(String old, String typed, {int? cursor}) =>
      formatter.formatEditUpdate(
        TextEditingValue(
          text: old,
          selection: TextSelection.collapsed(offset: old.length),
        ),
        TextEditingValue(
          text: typed,
          selection: TextSelection.collapsed(offset: cursor ?? typed.length),
        ),
      );

  group('AmountInputFormatter', () {
    test('groups thousands with dots as you type', () {
      expect(edit('2.500', '2.5000').text, '25.000');
      expect(edit('', '1250000').text, '1.250.000');
    });

    test('keeps the cursor at the end while typing', () {
      final value = edit('2.500', '2.5000');
      expect(value.selection.baseOffset, value.text.length);
    });

    test('keeps the cursor in front of the same digits mid-number', () {
      // "1.000" with "5" typed after the "1": "15.000", cursor after "5".
      final value = edit('1.000', '15.000', cursor: 2);
      expect(value.text, '15.000');
      expect(value.selection.baseOffset, 2);
    });

    test('drops anything that is not a digit, and leading zeros', () {
      expect(edit('', '-12a,5').text, '125');
      expect(edit('', '007').text, '7');
    });

    test('backspace on a dot deletes the digit before it', () {
      // "25.|000": backspace removes the ".", the formatter removes "5".
      expect(edit('25.000', '25000', cursor: 2).text, '2.000');
    });

    test('clearing the field leaves it empty, not "0"', () {
      expect(edit('5', '').text, '');
      expect(edit('', '0').text, '');
    });

    test('refuses more than $maxAmountDigits digits', () {
      const full = '9.999.999.999.999';
      expect(edit(full, '${full}9').text, full);
    });
  });

  test('formatAmountInput and parseAmountInput round-trip', () {
    expect(formatAmountInput(8500000), '8.500.000');
    expect(formatAmountInput(0), '');
    expect(parseAmountInput('8.500.000'), 8500000);
    expect(parseAmountInput(''), 0);
  });
}
