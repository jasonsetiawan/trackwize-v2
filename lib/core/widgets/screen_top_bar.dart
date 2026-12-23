import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A round button on the left (back ‹ or close ×), the title in the middle
/// and an optional round [action] on the right, as on the entry form.
class ScreenTopBar extends StatelessWidget {
  const ScreenTopBar({
    required this.title,
    this.close = false,
    this.action,
    super.key,
  });

  final String title;

  /// × (a form that slid up) instead of ‹ (a screen pushed from the side).
  final bool close;

  /// A [RoundIconButton] on the right, such as Archive.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        spacing: 8,
        children: [
          RoundIconButton(
            icon: close
                ? Icons.close_rounded
                : Icons.arrow_back_ios_new_rounded,
            tooltip: close ? 'Close' : 'Back',
            // Flutter (go_router): `pop` returns to the screen below.
            onPressed: () => context.pop(),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          // Balances the left button, so the title stays centred.
          action ?? const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// A 44 × 44 round button on the card colour.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.foreground,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      style: IconButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        foregroundColor: foreground,
        fixedSize: const Size.square(44),
      ),
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
    );
  }
}
