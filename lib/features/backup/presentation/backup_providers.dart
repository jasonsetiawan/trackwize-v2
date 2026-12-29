import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/backup/data/backup_repository.dart';
import 'package:trackwize/features/backup/data/safety_copy.dart';
import 'package:trackwize/features/backup/domain/backup_status.dart';
import 'package:trackwize/features/backup/domain/csv_export.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';

/// The copy an undo would bring back, or null if there is none.
//
// Flutter (Riverpod): a FutureProvider runs an async function once and
// shares its result, as `AsyncValue` (loading, data or error). autoDispose
// drops the result when no screen watches it, so Backup & export reads it
// afresh each time it opens. After a restore or an undo the screen calls
// `ref.invalidate` to read it again, like clearing a cache entry.
final safetyCopyProvider = FutureProvider.autoDispose<SafetyCopy?>(
  (ref) => ref.watch(restorerProvider).safetyCopy(),
);

/// What the two export rows would hold.
class ExportCounts {
  const ExportCounts({
    required this.month,
    required this.inMonth,
    required this.all,
    required this.since,
  });

  /// The month Transactions shows, and its entries and transfers.
  final Month month;
  final int inMonth;

  /// All entries and transfers, from the month of the oldest ([since], or
  /// null if there are none).
  final int all;
  final Month? since;
}

/// The export rows' counts, from everything in the database, read when the
/// screen opens (and after a restore or an undo).
final exportCountsProvider = FutureProvider.autoDispose<ExportCounts>((
  ref,
) async {
  final month = ref.watch(selectedMonthProvider);
  final data = await ref
      .watch(backupRepositoryProvider)
      .read(now: ref.watch(clockProvider)());
  return ExportCounts(
    month: month,
    inMonth: csvRows(data, month: month).length,
    all: csvRows(data).length,
    since: firstMonth(data),
  );
});
