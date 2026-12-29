import 'package:flutter/material.dart';

/// Asks before deleting: a sheet with what will be deleted, a red Delete
/// and a Cancel. Completes with true only if Delete was tapped.
/// [confirmLabel] is the red button's text. Each of [warnings] shows as a
/// red line in a box under the body ("BCA would go to -Rp 1.250.000").
Future<bool> showDeleteSheet(
  BuildContext context, {
  required String title,
  required String body,
  String confirmLabel = 'Delete',
  List<String> warnings = const [],
}) => showConfirmSheet(
  context,
  title: title,
  body: body,
  confirmLabel: confirmLabel,
  icon: Icons.delete_outline_rounded,
  destructive: true,
  warnings: warnings,
);

/// The same sheet for any question with a yes and a Cancel: [icon] in a
/// tile at the top, then [title], [body], [details] (such as a table), the
/// [warnings] and a grey [note] under them. A [destructive] sheet is red;
/// otherwise it uses the app's main colours (archiving an account can be
/// undone, so it isn't red).
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required IconData icon,
  bool destructive = false,
  Widget? details,
  List<String> warnings = const [],
  String? note,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    // Flutter (go_router): each tab has its own navigator, drawn under the
    // floating tab bar. The app's top navigator opens the sheet above
    // everything, so the bar can't cover its buttons.
    useRootNavigator: true,
    showDragHandle: true,
    // Several warnings can make the sheet taller than half the screen.
    isScrollControlled: true,
    builder: (context) => _ConfirmSheet(
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      icon: icon,
      destructive: destructive,
      details: details,
      warnings: warnings,
      note: note,
    ),
  );
  // Swiping the sheet away, or tapping outside it, gives null: no.
  return confirmed ?? false;
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.icon,
    required this.destructive,
    required this.details,
    required this.warnings,
    required this.note,
  });

  final String title;
  final String body;
  final String confirmLabel;
  final IconData icon;
  final bool destructive;
  final Widget? details;
  final List<String> warnings;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final pill = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      shape: const StadiumBorder(),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: destructive
                    ? scheme.errorContainer
                    : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                size: 26,
                color: destructive ? scheme.onErrorContainer : scheme.onSurface,
              ),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              body,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            ?details,
            if (warnings.isNotEmpty) _Warnings(warnings),
            if (note case final note?)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  note,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                FilledButton(
                  style: pill.copyWith(
                    backgroundColor: WidgetStatePropertyAll(
                      destructive ? scheme.error : scheme.primary,
                    ),
                    foregroundColor: WidgetStatePropertyAll(
                      destructive ? scheme.onError : scheme.onPrimary,
                    ),
                    textStyle: WidgetStatePropertyAll(
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  // Flutter: popping a route can return a value, here to
                  // the `await` in showConfirmSheet.
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(confirmLabel),
                ),
                FilledButton(
                  style: pill.copyWith(
                    backgroundColor: WidgetStatePropertyAll(
                      scheme.surfaceContainer,
                    ),
                    foregroundColor: WidgetStatePropertyAll(scheme.onSurface),
                    textStyle: WidgetStatePropertyAll(text.titleMedium),
                  ),
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The red box of warning lines.
class _Warnings extends StatelessWidget {
  const _Warnings(this.lines);

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: scheme.onErrorContainer,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          for (final line in lines)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: scheme.onErrorContainer,
                ),
                Expanded(child: Text(line, style: style)),
              ],
            ),
        ],
      ),
    );
  }
}
