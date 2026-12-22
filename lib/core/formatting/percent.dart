/// Whole percents of the total for each of [parts], adding up to exactly
/// 100 (or all zeros when the total is zero).
///
/// Largest remainder rounding: every part is rounded down, then the points
/// left over go to the parts that lost the most to rounding (ties to the
/// earlier part). So "36% · 26% · 38%" never reads as 99% or 101%. Parts
/// should not be negative.
List<int> wholePercents(List<int> parts) {
  final total = parts.fold<int>(0, (sum, p) => sum + p);
  if (total == 0) return List.filled(parts.length, 0);

  final exact = [for (final p in parts) p * 100 / total];
  final percents = [for (final x in exact) x.floor()];
  final leftover = 100 - percents.fold<int>(0, (sum, p) => sum + p);
  final byRemainder = [for (var i = 0; i < exact.length; i++) i]
    ..sort((a, b) {
      final diff = (exact[b] - percents[b]).compareTo(exact[a] - percents[a]);
      return diff != 0 ? diff : a.compareTo(b);
    });
  for (final i in byRemainder.take(leftover)) {
    percents[i]++;
  }
  return percents;
}

/// "26%", or "<1%" for a share too small to round up to 1.
String formatPercent(int percent) => percent == 0 ? '<1%' : '$percent%';
