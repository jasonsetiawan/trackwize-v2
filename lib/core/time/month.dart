import 'package:flutter/foundation.dart';

/// A calendar month in local time, such as December 2026.
///
/// Reports cover one month, from the 1st at 00:00 (inclusive) to the 1st of
/// the next month at 00:00 (exclusive). A half-open range like this has no
/// gaps or overlaps between months, unlike "the 1st to the 31st 23:59:59".
@immutable
class Month {
  /// Out-of-range months roll over: `Month(2026, 13)` is January 2027.
  //
  // Flutter: a `factory` constructor may return an existing or adjusted
  // instance instead of always building a new one, much like a static
  // `new()` in Rust that normalises its input.
  factory Month(int year, int month) {
    final normalised = DateTime(year, month);
    return Month._(normalised.year, normalised.month);
  }

  const Month._(this.year, this.month);

  /// The month that [moment] falls in.
  factory Month.of(DateTime moment) => Month(moment.year, moment.month);

  final int year;

  /// 1 (January) to 12 (December).
  final int month;

  /// The first moment of the month (inclusive).
  DateTime get start => DateTime(year, month);

  /// The first moment of the next month (exclusive).
  DateTime get end => DateTime(year, month + 1);

  // Day 0 of the next month is the last day of this one.
  int get daysInMonth => DateTime(year, month + 1, 0).day;

  /// The month as one integer, `YYYYMM` (202612 is December 2026), as the
  /// budgets table stores it. Later months have larger keys.
  int get key => year * 100 + month;

  /// The month a [key] stands for.
  factory Month.fromKey(int key) => Month(key ~/ 100, key % 100);

  Month get previous => Month(year, month - 1);
  Month get next => Month(year, month + 1);

  bool contains(DateTime moment) =>
      !moment.isBefore(start) && moment.isBefore(end);

  // Flutter: Dart compares objects by identity unless you override `==` and
  // `hashCode` together (like deriving PartialEq + Hash in Rust).
  @override
  bool operator ==(Object other) =>
      other is Month && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}
