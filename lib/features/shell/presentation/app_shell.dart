import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';

/// The frame around the three tabs: the current tab's screen, the floating
/// bottom bar and, on Transactions, the + button (hidden while selecting
/// entries to delete).
class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  /// Space the floating bar and the + button cover at the bottom. Tab
  /// screens pad their scrolling content by this much, so the last row can
  /// scroll clear of them.
  static const double bottomInset = 100;

  // Flutter (go_router): the shell gets this object from the router. It is
  // the widget showing the current branch, and it knows which tab is active
  // (`currentIndex`) and how to switch (`goBranch`).
  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (label: 'Transactions', icon: Icons.receipt_long_outlined),
    (label: 'Tracker', icon: Icons.bar_chart_rounded),
    (label: 'Portfolio', icon: Icons.account_balance_wallet_outlined),
  ];

  void _select(int index) => navigationShell.goBranch(
    index,
    // Tapping the tab you're already on returns it to its first screen.
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onTransactions = navigationShell.currentIndex == 0;
    final selecting = ref.watch(
      // Flutter (Riverpod): `select` watches one derived value, so the
      // shell rebuilds only when selecting starts or stops, not on every
      // tap that changes which rows are picked.
      entrySelectionProvider.select((picked) => picked.isNotEmpty),
    );
    // Flutter: a Stack paints its children on top of each other, last on
    // top, like layers. `Positioned` pins a child to the Stack's edges.
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: navigationShell),
          if (onTransactions && !selecting)
            Positioned(
              right: 20,
              bottom: 100 + MediaQuery.paddingOf(context).bottom,
              child: const _AddButton(),
            ),
          Positioned(
            left: 16,
            right: 16,
            // Above Android's gesture bar.
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
            child: _FloatingNavBar(
              tabs: _tabs,
              currentIndex: navigationShell.currentIndex,
              onSelect: _select,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Flutter: Material gives the circle its colour, shadow and ink
    // splash; InkWell makes it tappable. Semantics labels it for TalkBack.
    return Semantics(
      button: true,
      label: 'Add entry',
      child: Material(
        color: scheme.primary,
        shape: const CircleBorder(),
        elevation: 6,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push(AppRoutes.newEntry),
          child: SizedBox.square(
            dimension: 60,
            child: Icon(Icons.add_rounded, size: 30, color: scheme.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.tabs,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<({String label, IconData icon})> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.header,
      elevation: 8,
      shape: const StadiumBorder(),
      child: SizedBox(
        height: 68,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final (i, tab) in tabs.indexed)
              _NavItem(
                label: tab.label,
                icon: tab.icon,
                selected: i == currentIndex,
                onTap: () => onSelect(i),
              ),
          ],
        ),
      ),
    );
  }
}

/// One tab. The active one is a pill with its label; the others show only
/// their icon (TalkBack still reads the label).
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final foreground = selected ? colors.onNavActive : colors.onHeaderMuted;
    return Semantics(
      // Lets tests find this exact tab (its label also appears elsewhere).
      key: ValueKey('tab-$label'),
      button: true,
      selected: selected,
      label: label,
      // The label is drawn as text only when selected; this stops TalkBack
      // from reading it twice.
      excludeSemantics: true,
      // excludeSemantics also hides the InkWell's tap, so TalkBack needs
      // this one to switch tabs.
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        // Flutter: AnimatedContainer animates between old and new values
        // (width, colour) whenever it rebuilds with different ones, so the
        // pill grows smoothly when you switch tabs.
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          height: 48,
          padding: EdgeInsets.symmetric(horizontal: selected ? 18 : 13),
          decoration: ShapeDecoration(
            color: selected ? colors.navActive : Colors.transparent,
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: foreground),
              if (selected) ...[
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
