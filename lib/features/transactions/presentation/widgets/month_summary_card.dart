import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/report/domain/report_models.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';

/// The dark card at the top of Transactions: the month's net, with income
/// and spending beside each other.
class MonthSummaryCard extends ConsumerWidget {
  const MonthSummaryCard({required this.month, super.key});

  final Month month;

  static const _zero = MonthlySummary(income: 0, expense: 0);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Flutter (Riverpod): `.value` is the latest value, or null while the
    // first one loads. Showing zeros for that instant avoids a spinner
    // flashing inside the card.
    final summary = ref.watch(monthSummaryProvider(month)).value ?? _zero;
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    // Fine-tuned after the owner tried it (option B): a smaller net amount,
    // and Income / Spent under a thin line instead of in their own boxes.
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: colors.header,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Net this month',
            style: text.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.onHeaderMuted,
            ),
          ),
          const SizedBox(height: 2),
          // Flutter: FittedBox shrinks its child if it doesn't fit, so a
          // very large amount scales down instead of overflowing.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatSignedRupiah(summary.net),
              style: text.displaySmall?.copyWith(
                fontSize: 28,
                height: 34 / 28,
                letterSpacing: -0.84,
                color: colors.onHeader,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colors.headerDivider),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Figure(
                  label: 'Income',
                  amount: summary.income,
                  icon: Icons.south_west_rounded,
                  marker: colors.headerMoneyIn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Figure(
                  label: 'Spent',
                  amount: summary.expense,
                  icon: Icons.north_east_rounded,
                  marker: colors.headerMoneyOut,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Income or Spent: a coloured arrow, then the label over the amount.
class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.amount,
    required this.icon,
    required this.marker,
  });

  final String label;
  final int amount;
  final IconData icon;
  final Color marker;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: marker, shape: BoxShape.circle),
          child: Icon(icon, size: 12, color: colors.header),
        ),
        const SizedBox(width: 8),
        // Flutter: Expanded gives the text column the rest of the row, so
        // the FittedBox inside knows how much room it has to shrink into.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: text.bodySmall?.copyWith(
                  fontSize: 11,
                  color: colors.onHeaderMuted,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatRupiah(amount),
                  style: text.titleSmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colors.onHeader,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
