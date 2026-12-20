import 'package:flutter/material.dart';
import 'package:trackwize/core/widgets/coming_soon.dart';

/// The Portfolio tab: total balance and each account's balance.
///
/// Placeholder until the balances are built (later M3 step).
class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: ComingSoon(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Portfolio',
        message: 'Your accounts and their balances will be shown here.',
      ),
    );
  }
}
