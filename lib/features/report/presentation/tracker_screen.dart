import 'package:flutter/material.dart';
import 'package:trackwize/core/widgets/coming_soon.dart';

/// The Tracker tab: the monthly report. Built in M4; a placeholder until
/// then.
class TrackerScreen extends StatelessWidget {
  const TrackerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: ComingSoon(
        icon: Icons.bar_chart_rounded,
        title: 'Monthly report',
        message: 'Where your money went, by category and by day. Coming soon.',
      ),
    );
  }
}
