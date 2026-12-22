import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';
import 'package:trackwize/features/transactions/presentation/widgets/month_picker_sheet.dart';

/// "December 2026" with previous / next month buttons; the title opens the
/// month picker. Shared by Transactions and Tracker: both show the same
/// month (`selectedMonthProvider`).
class MonthBar extends ConsumerWidget {
  const MonthBar({required this.month, super.key});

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
