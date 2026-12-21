import 'package:intl/intl.dart';
import 'package:trackwize/core/time/month.dart';

final DateFormat _monthTitle = DateFormat('MMMM y');
final DateFormat _weekdayDay = DateFormat('EEE, d MMM');

/// `December 2026`.
String formatMonthTitle(Month month) => _monthTitle.format(month.start);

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
