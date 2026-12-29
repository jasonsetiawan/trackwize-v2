import 'package:intl/intl.dart';
import 'package:trackwize/core/time/month.dart';

final DateFormat _monthTitle = DateFormat('MMMM y');
final DateFormat _monthShort = DateFormat('MMM');
final DateFormat _monthName = DateFormat('MMMM');
final DateFormat _monthShortYear = DateFormat('MMM y');
final DateFormat _weekdayDay = DateFormat('EEE, d MMM');
final DateFormat _dayMonth = DateFormat('d MMM');
final DateFormat _dayMonthYear = DateFormat('d MMM y');
final DateFormat _weekdayDayYear = DateFormat('EEE, d MMM y');
final DateFormat _time = DateFormat('HH:mm');

/// `December 2026`.
String formatMonthTitle(Month month) => _monthTitle.format(month.start);

/// `Dec`, for the month picker's tiles.
String formatMonthShort(Month month) => _monthShort.format(month.start);

/// `Mar 2026`, inside a short line ("since Mar 2026").
String formatMonthShortYear(Month month) => _monthShortYear.format(month.start);

/// `December`, inside a sentence ("Compared with December").
String formatMonthName(Month month) => _monthName.format(month.start);

/// `Sun, 1 Nov`, always the date (no "Today"), e.g. for a chart's bars.
String formatWeekdayDate(DateTime day) => _weekdayDay.format(day);

/// A day header in the list: `Today`, `Yesterday`, else `Fri, 18 Dec`.
///
/// [day] and [today] can be any moment of their day; only the date counts.
String formatDayLabel(DateTime day, {required DateTime today}) {
  final date = DateTime(day.year, day.month, day.day);
  final todayDate = DateTime(today.year, today.month, today.day);
  if (date == todayDate) return 'Today';
  // Built from the calendar date, not by subtracting 24 hours, so a
  // daylight-saving change can't shift it.
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  if (date == yesterday) return 'Yesterday';
  return _weekdayDay.format(date);
}

/// The form's date chip: `Today, 20 Dec`, `Yesterday, 19 Dec`, else
/// `Fri, 18 Dec` (with the year if it isn't this year's).
String formatDateChip(DateTime day, {required DateTime today}) {
  final label = formatDayLabel(day, today: today);
  if (label == 'Today' || label == 'Yesterday') {
    return '$label, ${_dayMonth.format(day)}';
  }
  return day.year == today.year ? label : _weekdayDayYear.format(day);
}

/// A date inside a sentence: `20 Dec`, with the year if it isn't this
/// year's (`20 Dec 2025`).
String formatShortDate(DateTime day, {required DateTime today}) =>
    (day.year == today.year ? _dayMonth : _dayMonthYear).format(day);

/// `24 Dec 2026`, always with the year.
String formatFullDate(DateTime day) => _dayMonthYear.format(day);

/// `24 Dec 2026, 21:10`: a moment, such as when a backup was made.
String formatDateTime(DateTime moment) =>
    '${_dayMonthYear.format(moment)}, ${formatTime(moment)}';

/// `21:10`, on the 24-hour clock.
String formatTime(DateTime moment) => _time.format(moment);

/// How long ago [day] was, in calendar days: `today`, `yesterday`, else
/// `3 days ago`. A [day] after [today] (the phone's clock moved back) is
/// `today`.
String formatDaysAgo(DateTime day, {required DateTime today}) {
  // UTC dates, so a daylight-saving change can't make a day 23 hours.
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  return switch (days) {
    <= 0 => 'today',
    1 => 'yesterday',
    _ => '$days days ago',
  };
}
