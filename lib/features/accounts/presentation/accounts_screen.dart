import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/widgets/problem_snack_bar.dart';
import 'package:trackwize/core/widgets/screen_top_bar.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';
import 'package:trackwize/features/accounts/presentation/account_providers.dart';
import 'package:trackwize/features/accounts/presentation/widgets/account_badge.dart';

/// Settings › Accounts: the active accounts in display order (drag ≡ to
/// reorder), Add account, and the archived ones, which can be restored.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  /// The order just dragged to, shown until the database's stream catches
  /// up, so the row doesn't jump back for a frame.
  List<int>? _pendingOrder;

  bool _showArchived = false;

  List<AccountBalance> _inOrder(List<AccountBalance> active) {
    final pending = _pendingOrder;
    if (pending == null) return active;
    final saved = [for (final b in active) b.account.id];
    // The database has caught up: forget the pending order. (Changing a
    // field during build without setState is fine here: nothing else reads
    // it before the next build.)
    if (listEquals(saved, pending)) {
      _pendingOrder = null;
      return active;
    }
    final byId = {for (final b in active) b.account.id: b};
    // Flutter (Dart): `?expr` in a list literal adds the value only if it
    // isn't null, like `filter_map` in Rust.
    return [for (final id in pending) ?byId[id]];
  }

  Future<void> _reorder(List<AccountBalance> rows, int from, int to) async {
    // Flutter: ReorderableListView reports the new index as if the moved
    // row were still in place, so moving down needs one subtracted.
    final ids = [for (final b in rows) b.account.id];
    final moved = ids.removeAt(from);
    ids.insert(to > from ? to - 1 : to, moved);
    setState(() => _pendingOrder = ids);
    await ref.read(accountRepositoryProvider).reorder(ids);
  }

  Future<void> _restore(int id) async {
    try {
      await ref
          .read(accountRepositoryProvider)
          .setArchived(id, archived: false);
    } on ValidationException catch (e) {
      if (mounted) showProblemSnackBar(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allAccountBalancesProvider).value ?? const [];
    final rows = _inOrder([
      for (final b in all)
        if (!b.account.isArchived) b,
    ]);
    final archived = [
      for (final b in all)
        if (b.account.isArchived) b,
    ];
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
            const ScreenTopBar(title: 'Accounts'),
            Expanded(
              // Flutter: ReorderableListView is a ListView whose rows can be
              // dragged into a new order. `buildDefaultDragHandles: false`
              // means only the ≡ handle starts a drag (via
              // ReorderableDragStartListener), so tapping a row still opens
              // it and scrolling still scrolls.
              child: ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                buildDefaultDragHandles: false,
                itemCount: rows.length,
                onReorder: (from, to) => _reorder(rows, from, to),
                // The lifted row keeps its rounded card shape.
                proxyDecorator: (child, index, animation) => Material(
                  color: Colors.transparent,
                  elevation: 8,
                  shadowColor: Colors.black54,
                  borderRadius: BorderRadius.circular(24),
                  child: child,
                ),
                header: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
                  child: Text(
                    'Tap an account to edit it. Drag ≡ to change the order '
                    'used everywhere.',
                    style: muted,
                  ),
                ),
                itemBuilder: (context, i) => Padding(
                  // Flutter: each row of a ReorderableListView needs a key
                  // that stays with its data, so Flutter knows which row
                  // moved.
                  key: ValueKey('account-${rows[i].account.id}'),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AccountRow(item: rows[i], index: i),
                ),
                footer: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 6),
                    FilledButton.icon(
                      key: const ValueKey('add-account'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        shape: const StadiumBorder(),
                        textStyle: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () => context.push(AppRoutes.newAccount),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add account'),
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
                        for (final b in archived)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ArchivedRow(
                              item: b,
                              onRestore: () => _restore(b.account.id),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            'Archived accounts are hidden from Portfolio, the '
                            'total and the pickers. Their old entries keep '
                            'their name.',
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

/// An active account: badge, name over type, balance, and the ≡ handle.
class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.item, required this.index});

  final AccountBalance item;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final account = item.account;

    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 72,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => context.push(AppRoutes.editAccount(account.id)),
                child: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 4),
                  child: Row(
                    spacing: 12,
                    children: [
                      AccountBadge(account: account, size: 42, radius: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              account.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium,
                            ),
                            Text(
                              account.type.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        formatRupiah(item.balance),
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Flutter: wrapping the handle in ReorderableDragStartListener
            // makes pressing it start the drag of row [index] at once
            // (no long press).
            ReorderableDragStartListener(
              key: ValueKey('drag-${account.id}'),
              index: index,
              child: Semantics(
                label: 'Drag to reorder ${account.name}',
                child: SizedBox(
                  width: 50,
                  height: 72,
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

/// An archived account, greyed, with "Bank · Rp 0" and Restore.
class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({required this.item, required this.onRestore});

  final AccountBalance item;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = scheme.onSurfaceVariant;
    final account = item.account;

    return Container(
      height: 72,
      padding: const EdgeInsets.only(left: 14, right: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        spacing: 12,
        children: [
          // The badge without its colour: it no longer counts anywhere.
          Opacity(
            opacity: 0.45,
            child: AccountBadge(account: account, size: 42, radius: 14),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(color: muted),
                ),
                Text(
                  '${account.type.label} · ${formatRupiah(item.balance)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          FilledButton(
            key: ValueKey('restore-${account.id}'),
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
