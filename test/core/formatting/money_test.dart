import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/formatting/money.dart';

void main() {
  group('formatRupiah', () {
    test('zero', () => expect(formatRupiah(0), 'Rp 0'));
    test('thousands', () => expect(formatRupiah(2500), 'Rp 2.500'));
    test('millions', () => expect(formatRupiah(1250000), 'Rp 1.250.000'));
    test('negative', () => expect(formatRupiah(-15000), '-Rp 15.000'));
  });
}
