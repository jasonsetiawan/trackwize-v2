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

  test('a moment: date, year and 24-hour time', () {
    expect(
      formatDateTime(DateTime(2026, 12, 24, 21, 10)),
      '24 Dec 2026, 21:10',
    );
    expect(formatDateTime(DateTime(2027, 1, 2, 8, 5)), '2 Jan 2027, 08:05');
    expect(formatFullDate(DateTime(2026, 3, 1)), '1 Mar 2026');
    expect(formatMonthShortYear(Month(2026, 3)), 'Mar 2026');
  });

  test('days ago counts calendar days, not 24-hour spans', () {
    final today = DateTime(2026, 12, 26, 0, 30);
    expect(formatDaysAgo(DateTime(2026, 12, 26, 0, 1), today: today), 'today');
    // Late last night is yesterday, though it was under an hour ago.
    expect(
      formatDaysAgo(DateTime(2026, 12, 25, 23, 50), today: today),
      'yesterday',
    );
    expect(
      formatDaysAgo(DateTime(2026, 12, 24, 21, 10), today: today),
      '2 days ago',
    );
    expect(formatDaysAgo(DateTime(2025, 12, 26), today: today), '365 days ago');
    // The phone's clock went back: not "-1 days ago".
    expect(formatDaysAgo(DateTime(2026, 12, 27), today: today), 'today');
  });
}
