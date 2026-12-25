import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/budgets/data/budget_repository.dart';
import 'package:trackwize/features/budgets/domain/budget_report.dart';
import 'package:trackwize/features/report/presentation/report_providers.dart';

/// Each category's budget this month (by category id), for Settings and the
/// category form: what a change made today would replace.
//
// "This month" is read when the provider starts; autoDispose starts it
// again when the screens are next opened.
final currentBudgetsProvider = StreamProvider.autoDispose<Map<int, int>>(
  (ref) => ref
      .watch(budgetRepositoryProvider)
      .watchAmounts(Month.of(ref.watch(clockProvider)())),
);

/// The budgeted categories in [month], with their amounts.
final monthBudgetsProvider = StreamProvider.autoDispose
    .family<List<(Category, int)>, Month>(
      (ref, month) => ref.watch(budgetRepositoryProvider).watchMonth(month),
    );

/// The Tracker's Budgets card for [month]: its budgets against its spending.
final budgetReportProvider = Provider.autoDispose
    .family<AsyncValue<BudgetReport>, Month>((ref, month) {
      final budgets = ref.watch(monthBudgetsProvider(month));
      final spending = ref.watch(spendingByCategoryProvider(month));
      for (final part in [budgets, spending]) {
        if (part case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!budgets.hasValue || !spending.hasValue) return const AsyncLoading();
      return AsyncData(
        buildBudgetReport(
          month: month,
          now: ref.watch(clockProvider)(),
          budgets: budgets.requireValue,
          spending: spending.requireValue,
        ),
      );
    });
