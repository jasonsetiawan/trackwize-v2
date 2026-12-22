import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/features/report/domain/report_models.dart';
import 'package:trackwize/features/report/presentation/widgets/report_card.dart';

/// "Day by day": a bar per day, true to scale (rent day stands tall), with
/// a dashed line for the daily average. Tapping a bar shows that day's total
/// and dims the others; tapping it again goes back to the average.
class DailySpendingChart extends StatefulWidget {
  const DailySpendingChart({required this.report, super.key});

  final TrackerReport report;

  /// The day numbers that get a label under the chart.
  static const tickDays = [1, 8, 15, 22, 29];

  @override
  State<DailySpendingChart> createState() => _DailySpendingChartState();
}

class _DailySpendingChartState extends State<DailySpendingChart> {
  /// The tapped day (1 = the 1st), or null for none.
  int? _picked;

  bool _isFuture(int day) {
    final today = widget.report.today;
    return today != null && day > today;
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final days = report.days;
    final picked = _picked;

    final caption = picked == null
        ? 'Average ${formatRupiah(report.averagePerDay)} a day (dashed). '
              'Tap a bar.'
        : '${formatWeekdayDate(days[picked - 1].day)}: '
              '${formatRupiah(days[picked - 1].amount)} spent';

    final highest = days.reduce((a, b) => b.amount > a.amount ? b : a);
    final described =
        'Spending per day. Highest ${formatWeekdayDate(highest.day)}, '
        '${formatRupiah(highest.amount)}. '
        'Average ${formatRupiah(report.averagePerDay)} a day.';

    return ReportCard(
      title: 'Day by day',
      children: [
        const SizedBox(height: 4),
        // Flutter: a live region makes TalkBack read the caption out each
        // time it changes, here after a bar is tapped.
        Semantics(
          liveRegion: true,
          child: Text(
            caption,
            style: text.bodyMedium?.copyWith(
              fontSize: 14,
              height: 20 / 14,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
        // The bars can't be read one by one with TalkBack, so the chart is
        // one picture with a summary; the caption above carries the rest.
        Semantics(
          container: true,
          image: true,
          label: described,
          child: ExcludeSemantics(
            child: SizedBox(
              height: 160,
              // Flutter: LayoutBuilder hands over the width this widget gets,
              // so the bars can be sized to fill it exactly.
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    _chart(context, constraints.maxWidth),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: _Ticks(days: days.length, today: report.today),
        ),
      ],
    );
  }

  Widget _chart(BuildContext context, double width) {
    final report = widget.report;
    final scheme = Theme.of(context).colorScheme;
    final days = report.days;
    const gap = 3.0;
    final barWidth = math.max(
      1.0,
      (width - gap * (days.length - 1)) / days.length,
    );
    final maxY = math.max(1, days.fold(0, (m, d) => math.max(m, d.amount)));
    // A stub for empty and future days, so every day has a mark.
    final stub = maxY * 0.02;

    BarChartRodData rod(int day, int amount) {
      if (_isFuture(day)) {
        // Still to come: a small dashed outline.
        return BarChartRodData(
          toY: stub,
          width: barWidth,
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(2),
          borderSide: BorderSide(color: scheme.outline),
          borderDashArray: const [2, 2],
        );
      }
      final dimmed = _picked != null && _picked != day;
      return BarChartRodData(
        toY: amount == 0 ? stub : math.max(amount.toDouble(), stub),
        width: barWidth,
        // Off-white bars on the dark card, black on the white one.
        color: amount == 0
            ? scheme.outlineVariant
            : dimmed
            ? scheme.onSurface.withValues(alpha: 0.3)
            : scheme.onSurface,
        borderRadius: BorderRadius.circular(3),
      );
    }

    return BarChart(
      BarChartData(
        maxY: maxY.toDouble(),
        minY: 0,
        alignment: BarChartAlignment.spaceBetween,
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: [
          for (final (i, d) in days.indexed)
            BarChartGroupData(x: i, barRods: [rod(i + 1, d.amount)]),
        ],
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (report.averagePerDay > 0)
              HorizontalLine(
                y: report.averagePerDay.toDouble(),
                color: scheme.onSurfaceVariant,
                strokeWidth: 2,
                dashArray: const [6, 4],
              ),
          ],
        ),
        barTouchData: BarTouchData(
          // No built-in tooltip: the caption shows the tapped day.
          handleBuiltInTouches: false,
          // A tap anywhere in a bar's column counts, not only on the bar:
          // small days are only a few pixels tall.
          touchExtraThreshold: const EdgeInsets.only(
            top: 200,
            left: gap / 2,
            right: gap / 2,
          ),
          touchCallback: (event, response) {
            if (event is! FlTapUpEvent) return;
            final index = response?.spot?.touchedBarGroupIndex;
            if (index == null || _isFuture(index + 1)) return;
            setState(() => _picked = _picked == index + 1 ? null : index + 1);
          },
        ),
      ),
    );
  }
}

/// Day numbers under the bars: 1, 8, 15, 22, 29, with "Today" in place of
/// today's number.
class _Ticks extends StatelessWidget {
  const _Ticks({required this.days, required this.today});

  final int days;
  final int? today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    return SizedBox(
      height: 18,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const labelWidth = 48.0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final d in DailySpendingChart.tickDays)
                if (d <= days)
                  Positioned(
                    left:
                        (d - 0.5) / days * constraints.maxWidth -
                        labelWidth / 2,
                    width: labelWidth,
                    child: Text(
                      d == today ? 'Today' : '$d',
                      textAlign: TextAlign.center,
                      style: d == today
                          ? style?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            )
                          : style,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
