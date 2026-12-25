import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/core/widgets/form_parts.dart';
import 'package:trackwize/core/widgets/problem_snack_bar.dart';
import 'package:trackwize/core/widgets/screen_top_bar.dart';
import 'package:trackwize/features/budgets/presentation/budget_providers.dart';
import 'package:trackwize/features/categories/data/category_repository.dart';
import 'package:trackwize/features/categories/domain/category_form.dart';
import 'package:trackwize/features/categories/presentation/category_providers.dart';
import 'package:trackwize/features/report/presentation/widgets/report_card.dart';

/// Settings › Categories: the expense or the income list in display order
/// (drag ≡ to reorder), each expense row with its budget, Add category,
/// and the archived ones, which can be restored.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  CategoryKind _kind = CategoryKind.expense;

  /// The order just dragged to, shown until the database's stream catches
  /// up, so the row doesn't jump back for a frame (as on Accounts).
  List<int>? _pendingOrder;

  bool _showArchived = false;

  List<Category> _inOrder(List<Category> active) {
    final pending = _pendingOrder;
    if (pending == null) return active;
    final saved = [for (final c in active) c.id];
    if (listEquals(saved, pending)) {
      _pendingOrder = null;
      return active;
    }
    final byId = {for (final c in active) c.id: c};
    final ordered = [for (final id in pending) ?byId[id]];
    // The other list was picked meanwhile: the pending order isn't for it.
    return ordered.length == active.length ? ordered : active;
  }

  Future<void> _reorder(List<Category> rows, int from, int to) async {
    // ReorderableListView reports the new index as if the moved row were
    // still in place, so moving down needs one subtracted.
    final ids = [for (final c in rows) c.id];
    final moved = ids.removeAt(from);
    ids.insert(to > from ? to - 1 : to, moved);
    setState(() => _pendingOrder = ids);
    await ref.read(categoryRepositoryProvider).reorder(ids);
  }

  Future<void> _restore(int id) async {
    try {
      await ref
          .read(categoryRepositoryProvider)
          .setArchived(id, archived: false);
    } on ValidationException catch (e) {
      if (mounted) showProblemSnackBar(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allCategoriesProvider).value ?? const [];
    final budgets = ref.watch(currentBudgetsProvider).value ?? const {};
    final ofKind = [
      for (final c in all)
        if (c.kind == _kind) c,
    ];
    final rows = _inOrder([
      for (final c in ofKind)
        if (!c.isArchived) c,
    ]);
    final archived = [
      for (final c in ofKind)
        if (c.isArchived) c,
    ];
    final expense = _kind == CategoryKind.expense;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
      height: 1.45,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ScreenTopBar(title: 'Categories'),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                buildDefaultDragHandles: false,
                itemCount: rows.length,
                onReorder: (from, to) => _reorder(rows, from, to),
                proxyDecorator: (child, index, animation) => Material(
                  color: Colors.transparent,
                  elevation: 8,
                  shadowColor: Colors.black54,
                  borderRadius: BorderRadius.circular(22),
                  child: child,
                ),
                header: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _KindSwitch(
                      kind: _kind,
                      onChanged: (kind) => setState(() {
                        _kind = kind;
                        _pendingOrder = null;
                        _showArchived = false;
                      }),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
                      child: Text(
                        expense
                            ? 'Tap a category to edit it or set its monthly '
                                  'budget. Drag ≡ to change the order in the '
                                  'pickers.'
                            : 'Tap a category to edit it. Drag ≡ to change '
                                  'the order in the pickers. Income has no '
                                  'budgets.',
                        style: muted,
                      ),
                    ),
                  ],
                ),
                itemBuilder: (context, i) => Padding(
                  key: ValueKey('category-${rows[i].id}'),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CategoryRow(
                    category: rows[i],
                    subtitle: categorySubtitle(
                      rows[i],
                      budget: budgets[rows[i].id],
                    ),
                    index: i,
                  ),
                ),
                footer: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      key: const ValueKey('add-category'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        shape: const StadiumBorder(),
                        textStyle: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () =>
                          context.push(AppRoutes.newCategory(_kind)),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(
                        expense
                            ? 'Add expense category'
                            : 'Add income category',
                      ),
                    ),
                    if (archived.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _ArchivedToggle(
                        count: archived.length,
                        open: _showArchived,
                        onTap: () =>
                            setState(() => _showArchived = !_showArchived),
                      ),
                      if (_showArchived) ...[
                        for (final c in archived)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _ArchivedRow(
                              category: c,
                              onRestore: () => _restore(c.id),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            'Archived categories are hidden from the pickers '
                            'and have no budget. Their entries keep them, and '
                            'past reports still show them.',
                            style: muted,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Expense | Income, as two pills in a track.
class _KindSwitch extends StatelessWidget {
  const _KindSwitch({required this.kind, required this.onChanged});

  final CategoryKind kind;
  final ValueChanged<CategoryKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        spacing: 4,
        children: [
          for (final (k, label) in [
            (CategoryKind.expense, 'Expense'),
            (CategoryKind.income, 'Income'),
          ])
            Expanded(
              child: ChoiceTile(
                key: ValueKey('kind-${k.name}'),
                selected: k == kind,
                onTap: () => onChanged(k),
                height: 40,
                shape: const StadiumBorder(),
                // Unpicked, it sits on the track rather than a card of its own.
                builder: (fg, bold) => Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: fg,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// An active category: its icon tile, name over budget, and the ≡ handle.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.subtitle,
    required this.index,
  });

  final Category category;
  final String subtitle;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => context.push(AppRoutes.editCategory(category.id)),
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  child: Row(
                    spacing: 12,
                    children: [
                      CategoryIconTile(
                        icon: iconFor(category.iconKey),
                        color: AppTheme.categoryInk(
                          Color(category.colorValue),
                          Theme.of(context).brightness,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ReorderableDragStartListener(
              key: ValueKey('drag-${category.id}'),
              index: index,
              child: Semantics(
                label: 'Drag to reorder ${category.name}',
                child: SizedBox(
                  width: 50,
                  height: 64,
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Archived (1)" with a chevron that opens or closes the archived list.
class _ArchivedToggle extends StatelessWidget {
  const _ArchivedToggle({
    required this.count,
    required this.open,
    required this.onTap,
  });

  final int count;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      expanded: open,
      child: InkWell(
        key: const ValueKey('archived-toggle'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.only(left: 4, right: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Archived ($count)',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  open
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An archived category, greyed, with Restore.
class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({required this.category, required this.onRestore});

  final Category category;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = scheme.onSurfaceVariant;
    return Container(
      height: 64,
      padding: const EdgeInsets.only(left: 12, right: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        spacing: 12,
        children: [
          CategoryIconTile(icon: iconFor(category.iconKey), color: muted),
          Expanded(
            child: Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleSmall?.copyWith(
                color: muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          FilledButton(
            key: ValueKey('restore-${category.id}'),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.surfaceContainerHigh,
              foregroundColor: scheme.onSurface,
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 40),
            ),
            onPressed: onRestore,
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }
}
