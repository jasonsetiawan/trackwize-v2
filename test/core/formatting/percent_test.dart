import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/formatting/percent.dart';

void main() {
  group('wholePercents', () {
    test(
      'adds up to 100 by giving leftover points to the largest remainders',
      () {
        // Exact: 33.3, 33.3, 33.3. Floors give 99; the first tie gets the point.
        expect(wholePercents([1, 1, 1]), [34, 33, 33]);
        // Exact: 95.7 and 4.3.
        expect(wholePercents([957, 43]), [96, 4]);
      },
    );

    test('a tiny part can round to 0', () {
      expect(wholePercents([999, 1]), [100, 0]);
    });

    test('all zeros when there is nothing to split', () {
      expect(wholePercents([0, 0]), [0, 0]);
      expect(wholePercents([]), isEmpty);
    });
  });

  test('formatPercent shows <1% for a share that rounds to 0', () {
    expect(formatPercent(26), '26%');
    expect(formatPercent(0), '<1%');
  });
}
