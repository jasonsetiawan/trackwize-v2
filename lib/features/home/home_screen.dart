import 'package:flutter/material.dart';

/// Placeholder home screen. M3 and M4 replace it with the transaction list and
/// the monthly report.
//
// Flutter: Stateless again. Everything shown here is fixed text. When this
// screen later needs data from the database, it becomes a Riverpod
// `ConsumerWidget`. That is still "stateless" from the widget's point of view:
// the state lives in a provider and the widget just rebuilds when it changes.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Flutter: `context` is this widget's position in the tree. `Theme.of`
    // walks up the tree to find the nearest Theme, the one MaterialApp
    // provides.
    final theme = Theme.of(context);

    // Flutter: Scaffold is the standard page layout (app bar, body, FAB slot).
    return Scaffold(
      appBar: AppBar(title: const Text('Trackwize')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Your monthly report will live here.',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
