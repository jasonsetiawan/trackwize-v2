import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/app_info.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/settings/app_preferences.dart';
import 'package:trackwize/core/widgets/screen_top_bar.dart';
import 'package:trackwize/core/widgets/squash_switch.dart';
import 'package:trackwize/features/accounts/domain/account_form.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/features/accounts/presentation/account_providers.dart';
import 'package:trackwize/features/backup/domain/backup_status.dart';
import 'package:trackwize/features/budgets/presentation/budget_providers.dart';
import 'package:trackwize/features/categories/domain/category_form.dart';
import 'package:trackwize/features/categories/presentation/category_providers.dart';

/// Settings: the one home for managing the app's lists (D29), and its
/// theme. Accounts (M5a), Categories (M5b) and Backup & export (M6).
/// Opens from the gear on Portfolio.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(allAccountsProvider).value ?? const [];
    final categories = ref.watch(allCategoriesProvider).value ?? const [];
    final budgets = ref.watch(currentBudgetsProvider).value ?? const {};
    final lastBackup = ref.watch(lastBackupProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ScreenTopBar(title: 'Settings'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                children: [
                  const _SectionTitle('Manage'),
                  _SettingsRow(
                    key: const ValueKey('settings-accounts'),
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Accounts',
                    subtitle: accountsSummary(accounts),
                    onTap: () => context.push(AppRoutes.accounts),
                  ),
                  const SizedBox(height: 10),
                  _SettingsRow(
                    key: const ValueKey('settings-categories'),
                    icon: Icons.grid_view_rounded,
                    title: 'Categories',
                    subtitle: categoriesSummary(
                      categories,
                      budgets: budgets.length,
                    ),
                    onTap: () => context.push(AppRoutes.categories),
                  ),
                  const SizedBox(height: 18),
                  const _SectionTitle('Data'),
                  _SettingsRow(
                    key: const ValueKey('settings-backup'),
                    icon: Icons.verified_user_outlined,
                    title: 'Backup & export',
                    subtitle: lastBackupSummary(
                      lastBackup,
                      today: ref.watch(clockProvider)(),
                    ),
                    onTap: () => context.push(AppRoutes.backup),
                  ),
                  const SizedBox(height: 18),
                  const _SectionTitle('Appearance'),
                  _DarkModeRow(
                    // What's on screen: until the switch is first flipped,
                    // the theme follows the phone (a fresh install).
                    dark: Theme.of(context).brightness == Brightness.dark,
                    onChanged: (dark) => ref
                        .read(themeModeProvider.notifier)
                        .set(dark ? ThemeMode.dark : ThemeMode.light),
                  ),
                  const SizedBox(height: 18),
                  const _SectionTitle('About'),
                  MergeSemantics(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Trackwize',
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            displayVersion,
                            style: text.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Dark mode row: the whole row toggles, like a switch's label.
class _DarkModeRow extends StatelessWidget {
  const _DarkModeRow({required this.dark, required this.onChanged});

  final bool dark;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Flutter: MergeSemantics makes the row one TalkBack item, "Dark mode,
    // switch, on", instead of a text and a separate switch.
    return MergeSemantics(
      child: Material(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(!dark),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              spacing: 14,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                    size: 22,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Dark mode',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                SquashSwitch(
                  key: const ValueKey('dark-mode'),
                  value: dark,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// A card row: an icon tile, a title over a subtitle, and a › chevron.
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              spacing: 14,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 22),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(title, style: text.titleMedium),
                      Text(
                        subtitle,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
