import 'package:flutter/material.dart';

/// One section of the Tracker: a rounded card with a heading.
class ReportCard extends StatelessWidget {
  const ReportCard({
    required this.title,
    required this.children,
    this.action,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// A small button at the heading's right, such as Budgets' "Edit".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                // Flutter: `header: true` lets TalkBack users jump between
                // sections by heading, like an <h2> on a web page.
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                      height: 24 / 17,
                    ),
                  ),
                ),
              ),
              ?action,
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

/// A category's icon on a rounded tile, tinted with its colour, as on the
/// Transactions rows.
class CategoryIconTile extends StatelessWidget {
  const CategoryIconTile({
    required this.icon,
    required this.color,
    this.size = 40,
    super.key,
  });

  final IconData icon;

  /// The icon's colour (already adjusted for the mode).
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(icon, size: size / 2, color: color),
    );
  }
}
