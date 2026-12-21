import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/time/month.dart';

void main() {
  test('month title', () {
    expect(formatMonthTitle(Month(2026, 12)), 'December 2026');
  });

  group('formatDayLabel', () {
    final today = DateTime(2026, 12, 20, 9);

    test('today and yesterday by name, any time of day', () {
      expect(
        formatDayLabel(DateTime(2026, 12, 20, 23, 59), today: today),
        'Today',
      );
      expect(formatDayLabel(DateTime(2026, 12, 19), today: today), 'Yesterday');
    });

    test('other days as weekday, day and month', () {
      expect(
        formatDayLabel(DateTime(2026, 12, 18), today: today),
        'Fri, 18 Dec',
      );
    });

    test('yesterday across a month boundary', () {
      expect(
        formatDayLabel(DateTime(2026, 11, 30), today: DateTime(2026, 12)),
        'Yesterday',
      );
    });
  });

  test(
    'date chip: today and yesterday with the date; the year if not this year',
    () {
      final today = DateTime(2026, 12, 20, 9);
      expect(
        formatDateChip(DateTime(2026, 12, 20), today: today),
        'Today, 20 Dec',
      );
      expect(
        formatDateChip(DateTime(2026, 12, 19), today: today),
        'Yesterday, 19 Dec',
      );
      expect(
        formatDateChip(DateTime(2026, 12, 15), today: today),
        'Tue, 15 Dec',
      );
      expect(
        formatDateChip(DateTime(2025, 12, 15), today: today),
        'Mon, 15 Dec 2025',
      );
    },
  );

  test('short date: the year only when it is not this year', () {
    final today = DateTime(2026, 12, 20);
    expect(formatShortDate(DateTime(2026, 12, 1), today: today), '1 Dec');
    expect(formatShortDate(DateTime(2025, 12, 1), today: today), '1 Dec 2025');
  });
}
