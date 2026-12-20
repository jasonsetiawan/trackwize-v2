import 'package:flutter/material.dart';
import 'package:trackwize/core/widgets/coming_soon.dart';

/// The Transactions tab: the month's entries grouped by day.
///
/// Placeholder until the list is built (next M3 step).
class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Flutter: SafeArea pads its child away from the status bar and the
    // camera cutout, which the app otherwise draws under.
    return const SafeArea(
      child: ComingSoon(
        icon: Icons.receipt_long_outlined,
        title: 'Transactions',
        message: 'This month\'s entries will be listed here.',
      ),
    );
  }
}
