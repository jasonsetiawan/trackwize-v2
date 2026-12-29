import 'package:intl/intl.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/settings/app_preferences.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/backup/domain/backup.dart';

final NumberFormat _count = NumberFormat.decimalPattern('id_ID');

/// A count as the app shows it: `1.294`, with dots between thousands.
String formatCount(int n) => _count.format(n);

/// The Settings row's subtitle: `Last backup 2 days ago`, or
/// `Not backed up yet`.
String lastBackupSummary(LastBackup? last, {required DateTime today}) =>
    last == null
    ? 'Not backed up yet'
    : 'Last backup ${formatDaysAgo(last.at, today: today)}';

/// `1 entry or transfer`, `86 entries and transfers`.
String entriesAndTransfers(int n) =>
    n == 1 ? '1 entry or transfer' : '${formatCount(n)} entries and transfers';

/// What the undo sheet warns of: the entries and transfers added since the
/// restore, which undoing removes.
String undoLossWarning(int added) => switch (added) {
  0 => 'Changes made since the restore will be lost.',
  1 => '1 entry or transfer added since the restore will be lost.',
  _ =>
    '${formatCount(added)} entries and transfers added since the restore '
        'will be lost.',
};

/// The month of the oldest entry or transfer in [data], for the
/// "Everything" row (`since Mar 2026`), or null if there is none. A
/// transfer's fee is no older than its transfer, so it is left out.
Month? firstMonth(Backup data) {
  final fees = {for (final t in data.transfers) ?t.feeTransactionId};
  final dates = [
    for (final t in data.transactions)
      if (!fees.contains(t.id)) t.occurredAt,
    for (final t in data.transfers) t.occurredAt,
  ];
  if (dates.isEmpty) return null;
  return Month.of(dates.reduce((a, b) => a.isBefore(b) ? a : b));
}

/// `Restored today, 14:32`, `Restored yesterday, 09:05`, or
/// `Restored 20 Dec, 14:32`.
String restoredLabel(DateTime at, {required DateTime today}) {
  final day = formatDaysAgo(at, today: today);
  final when = day == 'today' || day == 'yesterday'
      ? day
      : formatShortDate(at, today: today);
  return 'Restored $when, ${formatTime(at)}';
}
