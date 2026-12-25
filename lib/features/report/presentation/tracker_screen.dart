import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/features/budgets/presentation/widgets/budgets_card.dart';
import 'package:trackwize/features/report/presentation/report_providers.dart';
import 'package:trackwize/features/report/presentation/widgets/category_breakdown.dart';
import 'package:trackwize/features/report/presentation/widgets/daily_spending_chart.dart';
import 'package:trackwize/features/report/presentation/widgets/month_comparison_card.dart';
import 'package:trackwize/features/shell/presentation/app_shell.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';
import 'package:trackwize/features/transactions/presentation/widgets/month_bar.dart';
import 'package:trackwize/features/transactions/presentation/widgets/month_summary_card.dart';

/// The Tracker tab: the monthly report, "where did my money go?".
///
/// One scrolling page for the month shown on Transactions too: the totals
/// card, budgets, spending by category, day by day, and the comparison
/// with last month. Read-only.
class TrackerScreen extends ConsumerWidget {
  const TrackerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final report = ref.watch(trackerReportProvider(month));

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: MonthBar(month: month)),
          SliverToBoxAdapter(child: MonthSummaryCard(month: month)),
          // Right under the totals (M5b): "am I within budget?" is the first
          // thing to check in a month in progress. Shown even when nothing
          // was spent yet: the budgets are all still left.
          SliverToBoxAdapter(
            child: BudgetsCard(key: ValueKey(('budgets', month)), month: month),
          ),
          ...switch (report) {
            AsyncData(:final value) when value.isEmpty => const [
              SliverToBoxAdapter(child: _EmptyReport()),
            ],
            // Flutter: each section gets a key made of its name and the
            // month. A new month means a new key, so Flutter builds fresh
            // State for it: a tapped bar or an open list doesn't carry over.
            AsyncData(:final value) => [
              SliverList.list(
                children: [
                  CategoryBreakdown(
                    key: ValueKey(('category', month)),
                    report: value,
                  ),
                  DailySpendingChart(
                    key: ValueKey(('daily', month)),
                    report: value,
                  ),
                  MonthComparisonCard(
                    key: ValueKey(('compare', month)),
                    comparison: value.comparison,
                  ),
                ],
              ),
            ],
            AsyncError(:final error) => [
              SliverToBoxAdapter(child: _LoadError(error: error)),
            ],
            _ => const [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            ],
          },
          // Room to scroll the last card clear of the + button and the bar.
          SliverToBoxAdapter(
            child: SizedBox(
              height:
                  AppShell.bottomInset +
                  20 +
                  MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when nothing was spent in the month.
class _EmptyReport extends StatelessWidget {
  const _EmptyReport();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.bar_chart_rounded,
              size: 30,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text('Nothing to report yet', style: text.titleLarge),
          const SizedBox(height: 12),
          Text(
            'Log this month\'s spending on Transactions and the report fills '
            'in here.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Shown if the report can't be read. Shouldn't happen; if it does, the
/// message helps tell what went wrong.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        'Couldn\'t load this report.\n$error',
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}
