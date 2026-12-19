import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/time/month.dart';

void main() {
  test('range is the 1st (inclusive) to the next 1st (exclusive)', () {
    final m = Month(2026, 12);
    expect(m.start, DateTime(2026, 12));
    expect(m.end, DateTime(2027));
    expect(m.contains(DateTime(2026, 12)), isTrue);
    expect(m.contains(DateTime(2026, 12, 31, 23, 59, 59)), isTrue);
    expect(m.contains(DateTime(2027)), isFalse);
    expect(m.contains(DateTime(2026, 11, 30, 23, 59, 59)), isFalse);
  });

  test('rolls over years', () {
    expect(Month(2026, 13), Month(2027, 1));
    expect(Month(2027, 1).previous, Month(2026, 12));
    expect(Month(2026, 12).next, Month(2027, 1));
  });

  test('days in month, including leap years', () {
    expect(Month(2026, 2).daysInMonth, 28);
    expect(Month(2028, 2).daysInMonth, 29);
    expect(Month(2026, 4).daysInMonth, 30);
    expect(Month(2026, 12).daysInMonth, 31);
  });

  test('of() and toString()', () {
    expect(Month.of(DateTime(2026, 3, 15, 10)), Month(2026, 3));
    expect(Month(2026, 3).toString(), '2026-03');
  });
}
