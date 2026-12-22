import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/shell/presentation/app_shell.dart';
import 'package:trackwize/features/transactions/data/entry_deleter.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transactions/domain/month_entries.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';
import 'package:trackwize/features/transactions/presentation/widgets/delete_sheet.dart';
import 'package:trackwize/features/transactions/presentation/widgets/entry_tile.dart';
import 'package:trackwize/features/transactions/presentation/widgets/month_picker_sheet.dart';
import 'package:trackwize/features/transactions/presentation/widgets/month_summary_card.dart';

/// The Transactions tab: a month switcher, the month's summary card, and
/// the month's entries grouped by day, newest first.
///
/// Long-pressing a row starts selecting: the month bar becomes "2
/// selected" with ✕ and a red trash button, and taps pick rows instead of
/// opening them.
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
    final selection = ref.watch(entrySelectionProvider);
    final entries = [
      for (final day in days.value ?? const <DayGroup>[]) ...day.entries,
    ];
    // Only what's on screen counts, in list order.
    final chosen = [
      for (final e in entries)
        if (selection.contains(e.ref)) e,
    ];
    final selecting = chosen.isNotEmpty;
    EntrySelection selector() => ref.read(entrySelectionProvider.notifier);

    // Flutter: a CustomScrollView scrolls a list of "slivers", pieces of a
    // scrolling area that can behave differently (a plain box, a header
    // that sticks). A ListView is a CustomScrollView with a single sliver.
    // SafeArea keeps it, and the sticky headers, below the status bar.
    // Flutter: PopScope decides what Android's back gesture does here.
    // While selecting, back stops selecting instead of leaving the app.
    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) selector().clear();
      },
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: selecting
                  ? _SelectionBar(
                      count: chosen.length,
                      onClose: () => selector().clear(),
                      onDelete: () => _deleteChosen(context, ref, chosen),
                    )
                  : _MonthBar(month: month),
            ),
            SliverToBoxAdapter(child: MonthSummaryCard(month: month)),
            // Flutter (Dart): a `switch` expression on the AsyncValue picks
            // what to show for each state; `...` spreads the chosen list of
            // slivers into this one.
            ...switch (days) {
              AsyncData(:final value) when value.isEmpty => const [
                SliverToBoxAdapter(child: _EmptyMonth()),
              ],
              AsyncData(:final value) => [
                for (final day in value)
                  _DaySection(
                    day: day,
                    today: today,
                    selected: selecting
                        ? {for (final e in chosen) e.ref}
                        : null,
                    onTap: (entry) => selecting
                        ? selector().toggle(entry.ref)
                        : context.push(AppRoutes.editEntry(entry.ref)),
                    onLongPress: (entry) => selector().toggle(entry.ref),
                  ),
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
      ),
    );
  }

  /// Asks once, then deletes all of [chosen] and stops selecting.
  Future<void> _deleteChosen(
    BuildContext context,
    WidgetRef ref,
    List<Entry> chosen,
  ) async {
    final summary = deleteManySummary(chosen);
    final n = chosen.length;
    final confirmed = await showDeleteSheet(
      context,
      title: summary.title,
      body: summary.body,
      confirmLabel: n == 1 ? 'Delete 1 entry' : 'Delete $n entries',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(entryDeleterProvider).deleteAll([
        for (final e in chosen) e.ref,
      ]);
    } on ValidationException catch (e) {
      // Nothing was deleted: the batch is all or nothing.
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    ref.read(entrySelectionProvider.notifier).clear();
  }
}

/// While selecting: ✕ to stop, how many are picked, and a red trash button.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.onClose,
    required this.onDelete,
  });

  final int count;
  final VoidCallback onClose;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        spacing: 8,
        children: [
          IconButton(
            style: IconButton.styleFrom(
              backgroundColor: scheme.surfaceContainer,
              fixedSize: const Size.square(44),
            ),
            tooltip: 'Stop selecting',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                '$count selected',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
          IconButton(
            style: IconButton.styleFrom(
              backgroundColor: scheme.surfaceContainer,
              foregroundColor: scheme.error,
              fixedSize: const Size.square(44),
            ),
            tooltip: 'Delete selected',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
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

    final title = formatMonthTitle(month);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 16, 8),
      child: Row(
        children: [
          // The title opens the month picker, to jump far without stepping
          // one month at a time.
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: 'Pick a month, now $title',
                excludeSemantics: true,
                // Without this, excludeSemantics would hide the tap too.
                onTap: () => _pickMonth(context, ref),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => _pickMonth(context, ref),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      height: 44,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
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

  Future<void> _pickMonth(BuildContext context, WidgetRef ref) async {
    final picked = await showMonthPicker(
      context,
      selected: month,
      current: Month.of(ref.read(clockProvider)()),
    );
    if (picked != null) ref.read(selectedMonthProvider.notifier).show(picked);
  }
}

/// One day: a header that sticks to the top while its entries scroll past,
/// then a rounded card of entries.
class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.day,
    required this.today,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final DayGroup day;
  final DateTime today;

  /// The picked entries, or null when not selecting.
  final Set<EntryRef>? selected;
  final ValueChanged<Entry> onTap;
  final ValueChanged<Entry> onLongPress;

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
                      selected: selected?.contains(entry.ref),
                      onTap: () => onTap(entry),
                      onLongPress: () => onLongPress(entry),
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
