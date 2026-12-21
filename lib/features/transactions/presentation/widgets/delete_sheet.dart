import 'package:flutter/material.dart';

/// Asks before deleting: a sheet with what will be deleted, a red Delete
/// and a Cancel. Completes with true only if Delete was tapped.
Future<bool> showDeleteSheet(
  BuildContext context, {
  required String title,
  required String body,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (context) => _DeleteSheet(title: title, body: body),
  );
  // Swiping the sheet away, or tapping outside it, gives null: no delete.
  return confirmed ?? false;
}

class _DeleteSheet extends StatelessWidget {
  const _DeleteSheet({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final pill = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      shape: const StadiumBorder(),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.delete_outline_rounded,
                size: 26,
                color: scheme.onErrorContainer,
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
            const SizedBox(height: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                FilledButton(
                  style: pill.copyWith(
                    backgroundColor: WidgetStatePropertyAll(scheme.error),
                    foregroundColor: WidgetStatePropertyAll(scheme.onError),
                    textStyle: WidgetStatePropertyAll(
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  // Flutter: popping a route can return a value, here to
                  // the `await` in showDeleteSheet.
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Delete'),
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
