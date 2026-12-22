import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/report/data/report_repository.dart';
import 'package:trackwize/features/report/domain/report_calculations.dart';
import 'package:trackwize/features/report/domain/report_models.dart';

// The Tracker's live queries, one set per month. `.autoDispose` closes them
// when no screen shows that month any more (as on Transactions).

final spendingByCategoryProvider = StreamProvider.autoDispose
    .family<List<CategorySpending>, Month>(
      (ref, month) =>
          ref.watch(reportRepositoryProvider).watchSpendingByCategory(month),
    );

final dailySpendingProvider = StreamProvider.autoDispose
    .family<List<DailyTotal>, Month>(
      (ref, month) =>
          ref.watch(reportRepositoryProvider).watchDailySpending(month),
    );

/// The month against last month: the same days while it's in progress.
//
// "Today" is read once, when the provider starts. Leaving the tab and coming
// back after midnight starts it again (autoDispose), so the window moves on.
final monthComparisonProvider = StreamProvider.autoDispose
    .family<MonthComparison, Month>((ref, month) {
      final window = ComparisonWindow.of(month, ref.watch(clockProvider)());
      return ref
          .watch(reportRepositoryProvider)
          .watchChanges(window)
          .map((changes) => compareMonths(window, changes));
    });

/// Everything the Tracker shows below the totals card.
///
/// Combines three live queries, like `monthDaysProvider` on Transactions: it
/// has a value once all three do, and shows the first error if any fails.
final trackerReportProvider = Provider.autoDispose
    .family<AsyncValue<TrackerReport>, Month>((ref, month) {
      final spending = ref.watch(spendingByCategoryProvider(month));
      final days = ref.watch(dailySpendingProvider(month));
      final comparison = ref.watch(monthComparisonProvider(month));

      final parts = [spending, days, comparison];
      for (final part in parts) {
        if (part case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!parts.every((p) => p.hasValue)) return const AsyncLoading();

      return AsyncData(
        buildTrackerReport(
          month: month,
          now: ref.watch(clockProvider)(),
          spending: spending.requireValue,
          days: days.requireValue,
          comparison: comparison.requireValue,
        ),
      );
    });
