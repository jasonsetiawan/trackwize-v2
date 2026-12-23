import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/widgets/screen_top_bar.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';
import 'package:trackwize/features/accounts/domain/account_form.dart';
import 'package:trackwize/features/accounts/presentation/account_providers.dart';
import 'package:trackwize/features/accounts/presentation/widgets/account_badge.dart';
import 'package:trackwize/features/shell/presentation/app_shell.dart';

/// The Portfolio tab: the total across all accounts, how it is spread over
/// them, and a card per account with its balance. The gear opens Settings;
/// a card opens its account's form.
class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(accountBalancesProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    if (balances case AsyncError(:final error)) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Couldn\'t load your accounts.\n$error',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error),
          ),
        ),
      );
    }
    // Zeros for the instant before the first value, as on Transactions.
    final items = balances.value ?? const <AccountBalance>[];

    return SafeArea(
      bottom: false,
      child: ListView(
        // Room to scroll the last cards clear of the floating bar.
        padding: EdgeInsets.only(
          bottom:
              AppShell.bottomInset + 20 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
            // Same height as the month bar on Transactions, so the titles
            // line up when switching tabs.
            child: SizedBox(
              height: 44,
              child: Row(
                children: [
                  Expanded(child: Text('Portfolio', style: text.headlineSmall)),
                  RoundIconButton(
                    key: const ValueKey('open-settings'),
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    onPressed: () => context.push(AppRoutes.settings),
                  ),
                ],
              ),
            ),
          ),
          _TotalCard(balances: items),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Text(
              'Accounts',
              style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _AccountGrid(balances: items),
          ),
        ],
      ),
    );
  }
}

/// The dark card: the total balance and the share bar with its legend.
class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.balances});

  final List<AccountBalance> balances;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final shares = balanceShares(balances);
    final owed = owedLine(balances);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: colors.header,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total balance',
            style: text.labelMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.onHeaderMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupiah(totalBalance(balances)),
              style: text.displaySmall?.copyWith(color: colors.onHeader),
            ),
          ),
          // What's owed on credit cards is already taken off the total.
          if (owed != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                owed,
                style: text.bodySmall?.copyWith(color: colors.onHeaderMuted),
              ),
            ),
          // No bar when no account holds money: there is nothing to split.
          if (shares.isNotEmpty) ...[
            const SizedBox(height: 16),
            _ShareBar(shares: shares),
          ],
        ],
      ),
    );
  }
}

/// One slice per account holding money, largest first, in the account's
/// colour, then a legend (dot, "BCA", "95%").
class _ShareBar extends StatelessWidget {
  const _ShareBar({required this.shares});

  final List<BalanceShare> shares;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    // Each slice in its account's own colour, the same as its badge (D21).
    Color shade(BalanceShare s) => Color(s.item.account.colorValue);
    final described = [
      for (final s in shares) '${s.item.account.name} ${formatSharePercent(s)}',
    ].join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        // Flutter: Semantics with `image: true` makes TalkBack read the bar
        // as one picture with this description, instead of skipping it.
        // `container: true` keeps it a separate item, not merged into the
        // card's other texts.
        Semantics(
          container: true,
          image: true,
          label: 'Share of the total: $described',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              // Flutter: in a Row, Expanded children share the free width in
              // proportion to their `flex`, like CSS flex-grow. Each slice's
              // flex is its share in tenths of a percent (at least 1, so a
              // tiny account still shows a sliver).
              // `stretch` makes each slice as tall as the bar: a ColoredBox
              // with no child would otherwise shrink to zero height.
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 3,
                children: [
                  for (final s in shares)
                    Expanded(
                      flex: (s.fraction * 1000).round().clamp(1, 1000),
                      child: ColoredBox(color: shade(s)),
                    ),
                ],
              ),
            ),
          ),
        ),
        // The legend repeats what the bar's description says.
        ExcludeSemantics(
          child: Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              for (final s in shares)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: shade(s),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      s.item.account.name,
                      style: text.labelMedium?.copyWith(color: colors.onHeader),
                    ),
                    Text(
                      formatSharePercent(s),
                      style: text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: colors.onHeaderMuted,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The accounts, two per row. Cards in a row are the same height.
class _AccountGrid extends StatelessWidget {
  const _AccountGrid({required this.balances});

  final List<AccountBalance> balances;

  @override
  Widget build(BuildContext context) {
    // Flutter: GridView would fix each card's height; with large text the
    // contents could overflow. Rows of two, each in an IntrinsicHeight, let
    // the taller card set the row's height instead.
    return Column(
      spacing: 12,
      children: [
        for (var i = 0; i < balances.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(child: _AccountCard(item: balances[i])),
                Expanded(
                  child: i + 1 < balances.length
                      ? _AccountCard(item: balances[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// An account's badge, "BCA · Bank" and its balance.
class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.item});

  final AccountBalance item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final account = item.account;

    // Flutter: MergeSemantics makes TalkBack read the card as one item
    // ("BCA · Bank, Rp 5.428.500, button") rather than separate texts.
    return MergeSemantics(
      child: Material(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('portfolio-account-${account.id}'),
          onTap: () => context.push(AppRoutes.editAccount(account.id)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 148),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AccountBadge(account: account, size: 42, radius: 14),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      '${account.name} · ${account.type.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatRupiah(item.balance),
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
