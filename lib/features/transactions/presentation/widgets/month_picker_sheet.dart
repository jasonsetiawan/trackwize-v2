import 'package:flutter/material.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/time/month.dart';

/// The earliest and latest years the picker offers. They match the entry
/// form's date picker, so every month that can hold an entry is reachable.
const int monthPickerFirstYear = 2000;
int monthPickerLastYear(Month current) => current.year + 1;

/// A sheet to jump to any month: arrows change the year, a tap on a month
/// picks it. [selected] is the month on screen, [current] today's month
/// (it gets a ring and a dot, and the "This month" button returns to it).
///
/// Completes with the picked month, or null if the sheet was dismissed.
Future<Month?> showMonthPicker(
  BuildContext context, {
  required Month selected,
  required Month current,
}) => showModalBottomSheet<Month>(
  context: context,
  // Above the floating tab bar, like the delete sheet.
  useRootNavigator: true,
  showDragHandle: true,
  builder: (context) => _MonthPickerSheet(selected: selected, current: current),
);

// Flutter: a StatefulWidget for the one thing that changes inside the sheet,
// the year being browsed. The widget itself is immutable; its State object
// lives on between rebuilds and holds `_year`, like a struct field behind a
// `&mut self`.
class _MonthPickerSheet extends StatefulWidget {
  const _MonthPickerSheet({required this.selected, required this.current});

  final Month selected;
  final Month current;

  @override
  State<_MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<_MonthPickerSheet> {
  // Flutter: `late` defers the first assignment to initState, which runs
  // once before the first build and can read `widget`.
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.selected.year;
  }

  void _pick(Month month) => Navigator.of(context).pop(month);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final lastYear = monthPickerLastYear(widget.current);
    final arrow = IconButton.styleFrom(
      backgroundColor: colors.sheetTile,
      disabledBackgroundColor: colors.sheetTile.withValues(alpha: 0.4),
      fixedSize: const Size.square(44),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            Row(
              children: [
                IconButton(
                  style: arrow,
                  tooltip: 'Previous year',
                  // A null onPressed disables the button at the first year.
                  onPressed: _year > monthPickerFirstYear
                      ? () => setState(() => _year--)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(fontSize: 20),
                  ),
                ),
                IconButton(
                  style: arrow,
                  tooltip: 'Next year',
                  onPressed: _year < lastYear
                      ? () => setState(() => _year++)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              // Tiles 52 px tall at the usual width; GridView sizes cells by
              // width ÷ this ratio.
              childAspectRatio: 2.2,
              // Flutter: shrinkWrap lets a GridView sit inside a Column (it
              // takes only the height it needs), and the physics stop it
              // scrolling on its own, since twelve tiles always fit.
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var m = 1; m <= 12; m++)
                  _MonthTile(
                    month: Month(_year, m),
                    selected: Month(_year, m) == widget.selected,
                    current: Month(_year, m) == widget.current,
                    onTap: () => _pick(Month(_year, m)),
                  ),
              ],
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                textStyle: text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => _pick(widget.current),
              child: const Text('This month'),
            ),
          ],
        ),
      ),
    );
  }
}

/// One month: filled when it's the month on screen; a ring and a dot when
/// it's this month.
class _MonthTile extends StatelessWidget {
  const _MonthTile({
    required this.month,
    required this.selected,
    required this.current,
    required this.onTap,
  });

  final Month month;
  final bool selected;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final foreground = selected ? scheme.onPrimary : scheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      label: [formatMonthTitle(month), if (current) 'this month'].join(', '),
      // excludeSemantics also hides the InkWell's tap from TalkBack, so the
      // label carries the tap itself.
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? scheme.primary : colors.sheetTile,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: current && !selected
              ? BorderSide(color: scheme.onSurface, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              Text(
                formatMonthShort(month),
                style: text.titleSmall?.copyWith(
                  fontWeight: selected || current
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: foreground,
                ),
              ),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: current ? foreground : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
