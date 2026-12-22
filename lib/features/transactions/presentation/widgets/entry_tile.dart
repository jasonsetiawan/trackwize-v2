import 'package:flutter/material.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/transactions/domain/month_entries.dart';

/// One row of a day card: an expense, an income or a transfer.
class EntryTile extends StatelessWidget {
  const EntryTile({
    required this.entry,
    this.onTap,
    this.onLongPress,
    this.selected,
    super.key,
  });

  final Entry entry;

  /// Opens the entry, or picks it while selecting.
  final VoidCallback? onTap;

  /// Starts selecting with this entry.
  final VoidCallback? onLongPress;

  /// Null when not selecting; otherwise whether this row is picked, shown
  /// by a round check box in front.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final selected = this.selected;

    // Flutter (Dart): a `switch` over a sealed class must handle every
    // subclass, or it won't compile, like `match` on a Rust enum.
    final row = switch (entry) {
      final TransactionEntry e => _RowData(
        icon: iconFor(e.category.iconKey),
        // A picked row is tinted surfaceContainerHigh itself, so its icon
        // tile steps up a shade to stay visible.
        iconBackground: selected ?? false
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerHigh,
        iconColor: AppTheme.categoryInk(
          Color(e.category.colorValue),
          scheme.brightness,
        ),
        title: e.title,
        subtitle: e.transaction.note == null
            ? e.account.name
            : '${e.category.name} · ${e.account.name}',
        amount: formatSignedRupiah(e.dayEffect),
        amountColor: e.isIncome ? colors.moneyIn : colors.moneyOut,
      ),
      TransferEntry(:final transfer) => _RowData(
        icon: Icons.swap_horiz_rounded,
        iconBackground: scheme.outlineVariant,
        iconColor: scheme.onSurface,
        title: entry.title,
        subtitle: transfer.note ?? 'Transfer',
        // Moving money between your own accounts is neither in nor out.
        amount: formatRupiah(transfer.amount),
        amountColor: scheme.onSurface,
        fee: transfer.fee > 0 ? '+ ${formatRupiah(transfer.fee)} fee' : null,
      ),
    };

    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    // Flutter: MergeSemantics makes TalkBack read the row as one item
    // ("Lunch, Food & Drinks · Cash, -Rp 25.000") instead of three.
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Ink(
            color: selected ?? false ? scheme.surfaceContainerHigh : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    if (selected != null) ...[
                      _CheckCircle(checked: selected),
                      const SizedBox(width: 12),
                    ],
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: row.iconBackground,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(row.icon, size: 20, color: row.iconColor),
                    ),
                    const SizedBox(width: 12),
                    // Flutter: Expanded gives the text whatever width the icon and
                    // amount leave, so a long description is cut with "…" rather
                    // than pushing the amount off screen.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.title,
                            style: text.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            row.subtitle,
                            style: muted,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          row.amount,
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: row.amountColor,
                          ),
                        ),
                        if (row.fee case final fee?) ...[
                          const SizedBox(height: 2),
                          Text(fee, style: muted),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round check box in front of a row while selecting.
class _CheckCircle extends StatelessWidget {
  const _CheckCircle({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Flutter: AnimatedContainer fades the fill in and out when `checked`
    // changes, instead of snapping.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? scheme.primary : Colors.transparent,
        border: Border.all(
          color: checked ? scheme.primary : scheme.onSurfaceVariant,
          width: 2,
        ),
      ),
      child: checked
          ? Icon(Icons.check_rounded, size: 16, color: scheme.onPrimary)
          : null,
    );
  }
}

/// What a row shows, worked out once per entry type.
class _RowData {
  const _RowData({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.amountColor,
    this.fee,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String amount;
  final Color amountColor;
  final String? fee;
}
