import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/shell/presentation/app_shell.dart';
import 'package:trackwize/features/transactions/domain/month_entries.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';
import 'package:trackwize/features/transactions/presentation/widgets/entry_tile.dart';
import 'package:trackwize/features/transactions/presentation/widgets/month_summary_card.dart';

/// The Transactions tab: a month switcher, the month's summary card, and
/// the month's entries grouped by day, newest first.
//
// Flutter (Riverpod): a ConsumerWidget is a StatelessWidget whose `build`
// also gets a `WidgetRef`. `ref.watch(provider)` reads a value and rebuilds
// this widget whenever it changes, so a new entry saved anywhere in the app
// shows up here without any refresh code.
class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final days = ref.watch(monthDaysProvider(month));
    final today = ref.watch(clockProvider)();

    // Flutter: a CustomScrollView scrolls a list of "slivers", pieces of a
    // scrolling area that can behave differently (a plain box, a header
    // that sticks). A ListView is a CustomScrollView with a single sliver.
    // SafeArea keeps it, and the sticky headers, below the status bar.
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _MonthBar(month: month)),
          SliverToBoxAdapter(child: MonthSummaryCard(month: month)),
          // Flutter (Dart): a `switch` expression on the AsyncValue picks
          // what to show for each state; `...` spreads the chosen list of
          // slivers into this one.
          ...switch (days) {
            AsyncData(:final value) when value.isEmpty => const [
              SliverToBoxAdapter(child: _EmptyMonth()),
            ],
            AsyncData(:final value) => [
              for (final day in value) _DaySection(day: day, today: today),
            ],
            AsyncError(:final error) => [
              SliverToBoxAdapter(child: _LoadError(error: error)),
            ],
            _ => const [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            ],
          },
          // Room to scroll the last day clear of the + button and the bar.
          SliverToBoxAdapter(
            child: SizedBox(
              height:
                  AppShell.bottomInset +
                  20 +
                  MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}

/// "December 2026" with previous / next month buttons.
class _MonthBar extends ConsumerWidget {
  const _MonthBar({required this.month});

  final Month month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Flutter (Riverpod): `ref.read` (not watch) inside a callback: we only
    // need the notifier at the moment of the tap, not to rebuild on it.
    SelectedMonth notifier() => ref.read(selectedMonthProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final style = IconButton.styleFrom(
      backgroundColor: scheme.surfaceContainer,
      fixedSize: const Size.square(44),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              formatMonthTitle(month),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          IconButton(
            style: style,
            tooltip: 'Previous month',
            onPressed: () => notifier().previous(),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          const SizedBox(width: 8),
          IconButton(
            style: style,
            tooltip: 'Next month',
            onPressed: () => notifier().next(),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

/// One day: a header that sticks to the top while its entries scroll past,
/// then a rounded card of entries.
class _DaySection extends StatelessWidget {
  const _DaySection({required this.day, required this.today});

  final DayGroup day;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant);

    // Flutter: SliverMainAxisGroup bundles slivers into one section. A
    // PinnedHeaderSliver inside it sticks to the top only while its own
    // section is on screen, then the next day's header pushes it away.
    return SliverMainAxisGroup(
      slivers: [
        PinnedHeaderSliver(
          child: ColoredBox(
            color: scheme.surface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      formatDayLabel(day.day, today: today),
                      style: label,
                    ),
                  ),
                  Text(formatSignedRupiah(day.total), style: label),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            // Flutter: Material with a shape clips its children to the
            // rounded corners, and gives tap ripples a surface to draw on.
            child: Material(
              color: scheme.surfaceContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, entry) in day.entries.indexed) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: scheme.outlineVariant,
                      ),
                    EntryTile(
                      entry: entry,
                      onTap: () => context.push(AppRoutes.editEntry(entry.ref)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shown when the month has no entries yet.
class _EmptyMonth extends StatelessWidget {
  const _EmptyMonth();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 30,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text('A fresh month', style: text.titleLarge),
          const SizedBox(height: 12),
          Text(
            'Tap + to log your first expense, income or transfer.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Shown if the month's data can't be read. Shouldn't happen; if it does,
/// the message helps tell what went wrong.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        'Couldn\'t load this month.\n$error',
        textAlign: TextAlign.center,
        style: TextStyle(color: scheme.error),
      ),
    );
  }
}
