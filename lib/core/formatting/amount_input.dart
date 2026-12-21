import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final NumberFormat _grouped = NumberFormat.decimalPattern('id_ID');

/// The most digits an amount field takes: up to Rp 9.999.999.999.999.
const int maxAmountDigits = 13;

/// An amount as it is typed in a field: `25.000`, or empty for zero.
String formatAmountInput(int amount) =>
    amount <= 0 ? '' : _grouped.format(amount);

/// The whole rupiah in an amount field's text; 0 if it is empty.
int parseAmountInput(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Keeps an amount field to digits, grouped with dots as you type
/// (`25000` shows as `25.000`).
//
// Flutter: a TextInputFormatter sees every edit (old and new text, plus the
// cursor) before the field shows it, and returns what to show instead. Like
// a validating setter that may rewrite its input.
class AmountInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = _digits(newValue.text);
    // Digits to the right of the cursor: the cursor goes back in front of
    // the same digits once the dots move.
    var digitsAfter = _digits(
      newValue.text.substring(newValue.selection.end),
    ).length;

    // Backspace on a dot deletes nothing visible; delete the digit before it.
    final deletedOnlyADot =
        digits == _digits(oldValue.text) &&
        newValue.text.length < oldValue.text.length;
    if (deletedOnlyADot) {
      final cut = digits.length - digitsAfter - 1;
      if (cut >= 0) {
        digits = digits.substring(0, cut) + digits.substring(cut + 1);
      }
    }

    digits = digits.replaceFirst(RegExp('^0+'), '');
    if (digits.length > maxAmountDigits) return oldValue;
    if (digits.isEmpty) return TextEditingValue.empty;

    final text = _grouped.format(int.parse(digits));
    digitsAfter = digitsAfter.clamp(0, digits.length);
    var cursor = text.length;
    for (var seen = 0; cursor > 0 && seen < digitsAfter; cursor--) {
      if (_isDigit(text.codeUnitAt(cursor - 1))) seen++;
    }
    // Sit right after the last digit typed, not after a dot ("15|.000").
    while (cursor > 0 && !_isDigit(text.codeUnitAt(cursor - 1))) {
      cursor--;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }

  static String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');

  static bool _isDigit(int codeUnit) => codeUnit >= 0x30 && codeUnit <= 0x39;
}
