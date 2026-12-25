import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/budgets/domain/budget_report.dart';
import 'package:trackwize/features/budgets/presentation/budget_providers.dart';
import 'package:trackwize/features/report/presentation/widgets/report_card.dart';

/// The Tracker's Budgets card (product question 5: "am I within budget?"):
/// a bar per budgeted category and one for all of them. Over budget is red;
/// in a month in progress, a tick on each bar marks today.
class BudgetsCard extends ConsumerWidget {
  const BudgetsCard({required this.month, super.key});

  final Month month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(budgetReportProvider(month));
    // Loading takes a moment at most; an error shows nothing rather than a
    // half-drawn card (the rest of the report still shows).
    final value = report.value;
    if (value == null) return const SizedBox.shrink();

    return ReportCard(
      title: 'Budgets',
      action: TextButton(
        key: const ValueKey('edit-budgets'),
        onPressed: () => context.push(AppRoutes.categories),
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
          minimumSize: const Size(44, 44),
          visualDensity: VisualDensity.compact,
        ),
        child: const Text('Edit'),
      ),
      children: value.isEmpty
          ? [const _NoBudgets()]
          : [
              _Caption(report: value, now: ref.watch(clockProvider)()),
              _TotalBox(report: value),
              for (final (i, line) in value.lines.indexed)
                _BudgetRow(line: line, pace: value.pace, first: i == 0),
            ],
    );
  }
}

/// What the bars cover: the days so far, or the whole month.
class _Caption extends StatelessWidget {
  const _Caption({required this.report, required this.now});

  final BudgetReport report;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final month = report.month;
    final text = switch (report.pace) {
      _? =>
        'Day ${now.day} of ${month.daysInMonth}. The tick marks today: a bar '
            'past it is spending faster than the month.',
      null when !now.isBefore(month.end) => 'All of ${formatMonthName(month)}.',
      null => '${formatMonthName(month)} hasn’t started yet.',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 14),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: 13,
          height: 18 / 13,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// All budgets together, on a slightly lighter box.
class _TotalBox extends StatelessWidget {
  const _TotalBox({required this.report});

  final BudgetReport report;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final status = _status(context, report.totalLeft);
    final inset = scheme.surfaceContainerHigh;
    return Semantics(
      label:
          'All budgets: ${formatRupiah(report.totalSpent)} of '
          '${formatRupiah(report.totalBudget)}, ${status.text}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: inset,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Row(
              children: [
                // Flutter: Expanded lets the label give way (with "…")
                // when a long amount needs the room, instead of the Row
                // overflowing past the card's edge.
                Expanded(
                  child: Text(
                    'All budgets',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  status.text,
                  style: text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: status.color,
                  ),
                ),
              ],
            ),
            Text.rich(
              TextSpan(
                text: formatRupiah(report.totalSpent),
                children: [
                  TextSpan(
                    text: ' of ${formatRupiah(report.totalBudget)}',
                    style: text.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              style: text.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            BudgetBar(
              key: const ValueKey('budget-bar-total'),
              used: report.totalBudget == 0
                  ? 0
                  : report.totalSpent / report.totalBudget,
              over: report.isOver,
              pace: report.pace,
              height: 8,
              ringColor: inset,
            ),
          ],
        ),
      ),
    );
  }
}

/// One budgeted category: name, what's left (or over), its bar, and
/// "Rp 250.000 of Rp 300.000 · 83%".
class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.line,
    required this.pace,
    required this.first,
  });

  final BudgetLine line;
  final double? pace;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final status = _status(context, line.left);
    final percent = (line.used * 100).round();
    final detail =
        '${formatRupiah(line.spent)} of ${formatRupiah(line.budget)} · '
        '$percent%';
    final category = line.category;
    return Semantics(
      key: ValueKey('budget-${category.id}'),
      label: '${category.name}: $detail, ${status.text}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: first
              ? null
              : Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Row(
          spacing: 12,
          children: [
            CategoryIconTile(
              icon: iconFor(category.iconKey),
              color: AppTheme.categoryInk(
                Color(category.colorValue),
                Theme.of(context).brightness,
              ),
              size: 36,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        status.text,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: status.color,
                        ),
                      ),
                    ],
                  ),
                  BudgetBar(
                    used: line.used,
                    over: line.isOver,
                    pace: pace,
                    height: 6,
                    ringColor: scheme.surfaceContainer,
                  ),
                  Text(
                    detail,
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A rounded bar filled to [used] (capped at full), red when [over], with
/// a thin "today" tick at [pace] when the month is in progress.
class BudgetBar extends StatelessWidget {
  const BudgetBar({
    required this.used,
    required this.over,
    required this.pace,
    required this.height,
    required this.ringColor,
    super.key,
  });

  final double used;
  final bool over;
  final double? pace;
  final double height;

  /// The background around the tick, so it shows on the filled part too.
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = over
        ? AppColors.of(context).moneyOut
        : scheme.onSurfaceVariant;
    // Flutter: LayoutBuilder hands over the space the parent gives (here the
    // bar's width), so the fill and the tick can be placed in pixels.
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final tickHeight = height * 2;
        return SizedBox(
          height: tickHeight,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: height,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
              Container(
                key: const ValueKey('budget-fill'),
                width: width * used.clamp(0, 1),
                height: height,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
              if (pace case final pace?)
                Positioned(
                  key: const ValueKey('budget-tick'),
                  left: width * pace - 1,
                  top: 0,
                  child: Container(
                    width: 2,
                    height: tickHeight,
                    decoration: BoxDecoration(
                      color: scheme.onSurface,
                      borderRadius: BorderRadius.circular(1),
                      boxShadow: [BoxShadow(color: ringColor, spreadRadius: 2)],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// "Rp 50.000 left" in grey, or "Rp 50.000 over" in red.
({String text, Color color}) _status(BuildContext context, int left) => left < 0
    ? (
        text: '${formatRupiah(-left)} over',
        color: AppColors.of(context).moneyOut,
      )
    : (
        text: '${formatRupiah(left)} left',
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

/// No category has a budget this month.
class _NoBudgets extends StatelessWidget {
  const _NoBudgets();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Text(
            'No budgets yet. Give a category a monthly budget and see here '
            'how much of it is left.',
            style: text.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        FilledButton(
          key: const ValueKey('set-a-budget'),
          onPressed: () => context.push(AppRoutes.categories),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
            textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          child: const Text('Set a budget'),
        ),
      ],
    );
  }
}
