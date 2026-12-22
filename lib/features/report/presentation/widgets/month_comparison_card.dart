import 'package:flutter/material.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/report/domain/report_models.dart';
import 'package:trackwize/features/report/presentation/widgets/report_card.dart';

/// What last month is called in the headline: "October", or "1–22 Nov"
/// while this month is in progress.
String previousLabel(ComparisonWindow window) {
  final previous = window.month.previous;
  final days = window.sameDays;
  return days == null
      ? formatMonthName(previous)
      : '1–$days ${formatMonthShort(previous)}';
}

/// "Spent 12% more than October", "Spent 27% less than 1–22 Nov".
String comparisonHeadline(MonthComparison c) {
  final label = previousLabel(c.window);
  final percent = c.percentChange;
  if (percent == null) return 'Nothing spent in $label to compare with';
  if (percent == 0) return 'About the same as $label';
  return 'Spent ${percent.abs()}% ${percent > 0 ? 'more' : 'less'} than $label';
}

/// "Compared with October": a headline on total spending, then the three
/// categories that went up most and the three that went down most. "Show
/// all" adds the rest. Red means spent more, green spent less.
class MonthComparisonCard extends StatefulWidget {
  const MonthComparisonCard({required this.comparison, super.key});

  final MonthComparison comparison;

  @override
  State<MonthComparisonCard> createState() => _MonthComparisonCardState();
}

class _MonthComparisonCardState extends State<MonthComparisonCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.comparison;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final days = c.window.sameDays;

    return ReportCard(
      title: 'Compared with ${formatMonthName(c.window.month.previous)}',
      children: [
        const SizedBox(height: 4),
        Text(
          comparisonHeadline(c),
          style: text.titleLarge?.copyWith(
            fontSize: 20,
            height: 26 / 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        Text(
          '${formatRupiah(c.currentTotal)} vs ${formatRupiah(c.previousTotal)}'
          '${days == null ? '' : ', the same $days days'}',
          style: text.bodySmall?.copyWith(
            fontSize: 13,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (c.ups.isNotEmpty) _Group(label: 'Went up', changes: c.ups),
        if (c.downs.isNotEmpty) _Group(label: 'Went down', changes: c.downs),
        // Flutter: AnimatedSize grows and shrinks smoothly when its child's
        // height changes, here when "Show all" opens the rest.
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: _showAll && c.others.isNotEmpty
              ? _Group(label: 'Everything else', changes: c.others)
              : const SizedBox(width: double.infinity),
        ),
        if (c.others.isNotEmpty) ...[
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              backgroundColor: scheme.surfaceContainerHigh,
              foregroundColor: scheme.onSurface,
            ),
            onPressed: () => setState(() => _showAll = !_showAll),
            iconAlignment: IconAlignment.end,
            icon: Icon(
              _showAll
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
            ),
            label: Text(
              _showAll ? 'Show less' : 'Show all ${c.categoryCount} categories',
            ),
          ),
        ],
      ],
    );
  }
}

/// "Went up" and its rows.
class _Group extends StatelessWidget {
  const _Group({required this.label, required this.changes});

  final String label;
  final List<CategoryChange> changes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 2),
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        for (final (i, change) in changes.indexed) ...[
          if (i > 0)
            Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
          _ChangeRow(change: change),
        ],
      ],
    );
  }
}

/// One category: "Food & Drinks", "Rp 1.240.000 vs Rp 980.000", "+Rp 260.000".
class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.change});

  final CategoryChange change;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final c = change;
    final detail = c.previous == 0
        ? 'New, nothing last month'
        : c.current == 0
        ? 'None this month, ${formatRupiah(c.previous)} before'
        : '${formatRupiah(c.current)} vs ${formatRupiah(c.previous)}';
    final (delta, deltaColor) = switch (c.delta) {
      0 => ('No change', scheme.onSurfaceVariant),
      > 0 => (formatSignedRupiah(c.delta), colors.moneyOut),
      _ => (formatSignedRupiah(c.delta), colors.moneyIn),
    };

    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            CategoryIconTile(
              icon: iconFor(c.category.iconKey),
              color: AppTheme.categoryInk(
                Color(c.category.colorValue),
                Theme.of(context).brightness,
              ),
              size: 36,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    c.category.name,
                    style: text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    detail,
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              delta,
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: deltaColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
