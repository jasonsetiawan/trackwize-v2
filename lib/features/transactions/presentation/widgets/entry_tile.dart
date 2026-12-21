import 'package:flutter/material.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/transactions/domain/month_entries.dart';

/// One row of a day card: an expense, an income or a transfer.
class EntryTile extends StatelessWidget {
  const EntryTile({required this.entry, this.onTap, super.key});

  final Entry entry;

  /// Opens the entry (to edit or delete it).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);

    // Flutter (Dart): a `switch` over a sealed class must handle every
    // subclass, or it won't compile, like `match` on a Rust enum.
    final row = switch (entry) {
      final TransactionEntry e => _RowData(
        icon: iconFor(e.category.iconKey),
        iconBackground: scheme.surfaceContainerHigh,
        iconColor: AppTheme.categoryInk(
          Color(e.category.colorValue),
          scheme.brightness,
        ),
        // The description leads; without one, the category does.
        title: e.transaction.note ?? e.category.name,
        subtitle: e.transaction.note == null
            ? e.account.name
            : '${e.category.name} · ${e.account.name}',
        amount: formatSignedRupiah(e.dayEffect),
        amountColor: e.isIncome ? colors.moneyIn : colors.moneyOut,
      ),
      TransferEntry(:final transfer, :final from, :final to) => _RowData(
        icon: Icons.swap_horiz_rounded,
        iconBackground: scheme.outlineVariant,
        iconColor: scheme.onSurface,
        title: '${from.name} → ${to.name}',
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
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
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
