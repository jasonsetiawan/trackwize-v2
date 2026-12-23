import 'package:flutter/material.dart';

/// Shows [message] in the app's red snack bar with a warning icon (D24),
/// replacing one already showing, so tapping Save twice doesn't queue a
/// second. [bottom] lifts it above a screen's Save button.
void showProblemSnackBar(
  BuildContext context,
  String message, {
  double bottom = 0,
}) {
  final scheme = Theme.of(context).colorScheme;
  // Flutter: ScaffoldMessenger shows snack bars for the screen.
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        margin: EdgeInsets.fromLTRB(20, 0, 20, bottom + 8),
        duration: const Duration(seconds: 4),
        content: Row(
          spacing: 10,
          children: [
            Icon(Icons.error_outline_rounded, color: scheme.error),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}
