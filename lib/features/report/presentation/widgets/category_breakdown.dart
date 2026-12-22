import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/formatting/percent.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/report/domain/report_models.dart';
import 'package:trackwize/features/report/presentation/widgets/report_card.dart';

/// "Spending by category": a donut of the top 5 categories plus one grey
/// slice for the rest, then the same top 5 as a list, and a grey "N more
/// categories" row that opens the rest.
//
// Flutter: a StatefulWidget keeps state that only this widget cares about
// (here: is the list open?) in its `State` object, which survives rebuilds.
// App-wide state lives in Riverpod providers instead. The screen gives this
// widget a key per month, so another month starts closed again.
class CategoryBreakdown extends StatefulWidget {
  const CategoryBreakdown({required this.report, super.key});

  final TrackerReport report;

  @override
  State<CategoryBreakdown> createState() => _CategoryBreakdownState();
}

class _CategoryBreakdownState extends State<CategoryBreakdown> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final rows = _open ? report.categories : report.top;
    // Share bars are relative to the biggest category, which fills its bar.
    final largest = report.categories.first.amount;

    return ReportCard(
      title: 'Spending by category',
      children: [
        const SizedBox(height: 16),
        Center(child: _Donut(report: report)),
        const SizedBox(height: 16),
        for (final c in rows)
          _ShareRow(
            icon: CategoryIconTile(
              icon: iconFor(c.category.iconKey),
              color: AppTheme.categoryInk(
                Color(c.category.colorValue),
                Theme.of(context).brightness,
              ),
            ),
            name: c.category.name,
            amount: c.amount,
            fraction: c.amount / largest,
            percent: c.percent,
            color: AppTheme.categoryChart(
              Color(c.category.colorValue),
              Theme.of(context).brightness,
            ),
          ),
        if (report.rest.isNotEmpty)
          _MoreRow(
            open: _open,
            count: report.rest.length,
            amount: report.restAmount,
            fraction: report.restAmount / largest,
            percent: report.restPercent,
            // Flutter: `setState` tells Flutter this State changed, so
            // `build` runs again with the new value (like a re-render).
            onTap: () => setState(() => _open = !_open),
          ),
      ],
    );
  }
}

/// The donut, with the month's spending in its hole.
class _Donut extends StatelessWidget {
  const _Donut({required this.report});

  final TrackerReport report;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final brightness = Theme.of(context).brightness;
    final total = formatRupiah(report.totalSpent);
    final sub = report.today == null
        ? 'in ${formatMonthName(report.month)}'
        : 'so far';
    final described = [
      for (final c in report.top)
        '${c.category.name} ${formatPercent(c.percent)}',
      if (report.rest.isNotEmpty) '${report.rest.length} more',
    ].join(', ');

    // Flutter: fl_chart draws from plain data classes. A PieChart is a list
    // of sections (value + colour); `centerSpaceRadius` makes it a donut.
    // Values are doubles here only for drawing; the money stays int (D3).
    return Semantics(
      container: true,
      image: true,
      label: 'Spent $total $sub. By category: $described',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  sectionsSpace: 2,
                  centerSpaceRadius: 68,
                  pieTouchData: PieTouchData(enabled: false),
                  sections: [
                    for (final c in report.top)
                      _section(
                        c.amount,
                        AppTheme.categoryChart(
                          Color(c.category.colorValue),
                          brightness,
                        ),
                      ),
                    if (report.rest.isNotEmpty)
                      _section(report.restAmount, scheme.onSurfaceVariant),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Spent',
                    style: text.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    width: 124,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        total,
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.36,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  PieChartSectionData _section(int amount, Color color) => PieChartSectionData(
    value: amount.toDouble(),
    color: color,
    radius: 32,
    showTitle: false,
  );
}

/// One category: icon, name and amount, then its share bar and percent.
class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.icon,
    required this.name,
    required this.amount,
    required this.fraction,
    required this.percent,
    required this.color,
  });

  final Widget icon;
  final String name;
  final int amount;

  /// The bar's length, 0–1 of the biggest category's.
  final double fraction;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: _NameAmountBar(
                name: name,
                amount: formatRupiah(amount),
                fraction: fraction,
                percent: percent,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The grey row under the top 5: "6 more categories" with their total, or
/// "Show fewer" once open.
class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.open,
    required this.count,
    required this.amount,
    required this.fraction,
    required this.percent,
    required this.onTap,
  });

  final bool open;
  final int count;
  final int amount;
  final double fraction;
  final int percent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = open ? 'Show fewer' : '$count more categories';
    return Column(
      children: [
        Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
        Semantics(
          button: true,
          expanded: open,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CategoryIconTile(
                      icon: open
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: open
                          ? Text(
                              name,
                              style: Theme.of(context).textTheme.titleSmall,
                            )
                          : _NameAmountBar(
                              name: name,
                              amount: formatRupiah(amount),
                              fraction: fraction,
                              percent: percent,
                              color: scheme.onSurfaceVariant,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Name and amount on one line; under them a thin bar and the percent.
class _NameAmountBar extends StatelessWidget {
  const _NameAmountBar({
    required this.name,
    required this.amount,
    required this.fraction,
    required this.percent,
    required this.color,
  });

  final String name;
  final String amount;
  final double fraction;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: text.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              amount,
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: ColoredBox(
                    color: scheme.surfaceContainerHigh,
                    // Flutter: FractionallySizedBox sizes its child to a
                    // fraction of the space it's given, like `width: 40%`.
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: fraction.clamp(0.02, 1.0),
                      child: ColoredBox(color: color),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text(
                formatPercent(percent),
                textAlign: TextAlign.right,
                style: text.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
