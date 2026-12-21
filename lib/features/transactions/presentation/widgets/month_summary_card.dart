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

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.header,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Net this month',
            style: text.labelMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.onHeaderMuted,
            ),
          ),
          const SizedBox(height: 4),
          // Flutter: FittedBox shrinks its child if it doesn't fit, so a
          // very large amount scales down instead of overflowing.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatSignedRupiah(summary.net),
              style: text.displaySmall?.copyWith(color: colors.onHeader),
            ),
          ),
          const SizedBox(height: 18),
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

/// One of the two small cards: a coloured arrow, a label and an amount.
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.headerChip,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: marker,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14, color: colors.header),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: text.bodySmall?.copyWith(color: colors.onHeaderMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupiah(amount),
              style: text.titleMedium?.copyWith(color: colors.onHeader),
            ),
          ),
        ],
      ),
    );
  }
}
