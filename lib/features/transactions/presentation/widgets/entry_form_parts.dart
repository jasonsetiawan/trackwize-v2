import 'package:flutter/material.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/accounts/presentation/widgets/account_badge.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';

// The building blocks of the entry form. They only draw and report taps;
// the form screen holds the state.

/// A small grey label above a field ("Amount", "Category").
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.labelMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

/// A red message with a warning icon, under a field.
class FieldError extends StatelessWidget {
  const FieldError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(Icons.error_outline_rounded, size: 18, color: color),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// The Expense / Income / Transfer switch. Modes not in [enabled] are
/// greyed out (when editing, a transaction can't become a transfer).
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({
    required this.mode,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final EntryMode mode;
  final Set<EntryMode> enabled;
  final ValueChanged<EntryMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = Theme.of(context).textTheme.labelLarge;
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        spacing: 4,
        children: [
          for (final option in EntryMode.values)
            Expanded(
              child: _Segment(
                label: option.label,
                selected: option == mode,
                onTap: enabled.contains(option)
                    ? () => onChanged(option)
                    : null,
                style: label,
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.style,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected
        ? scheme.onPrimary
        : scheme.onSurface.withValues(alpha: onTap == null ? 0.38 : 1);
    // Flutter: Semantics adds what TalkBack should announce; here, which
    // option is selected. Material + InkWell draw the ripple on tap.
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? scheme.primary : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Center(
              child: Text(
                label,
                style: style?.copyWith(
                  color: foreground,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The category grid: four per row, the picked one inverted.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final List<Category> categories;
  final int? selectedId;
  final ValueChanged<int> onSelected;

  static const _perRow = 4;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 12,
      children: [
        for (var start = 0; start < categories.length; start += _perRow)
          Row(
            spacing: 6,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = start; i < start + _perRow; i++)
                Expanded(
                  child: i < categories.length
                      ? _CategoryCell(
                          category: categories[i],
                          selected: categories[i].id == selectedId,
                          onTap: () => onSelected(categories[i].id),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}

class _CategoryCell extends StatelessWidget {
  const _CategoryCell({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            spacing: 6,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primary
                      : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  iconFor(category.iconKey),
                  size: 22,
                  color: selected
                      ? scheme.onPrimary
                      : AppTheme.categoryInk(
                          Color(category.colorValue),
                          scheme.brightness,
                        ),
                ),
              ),
              Text(
                category.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded chip with a small round icon, such as the account or date.
class PillChip extends StatelessWidget {
  const PillChip({
    required this.leading,
    required this.label,
    required this.onTap,
    this.problem = false,
    super.key,
  });

  final Widget leading;
  final String label;
  final VoidCallback onTap;

  /// Outlined in red: the account a blocked save would leave short.
  final bool problem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      shape: StadiumBorder(
        side: problem
            ? BorderSide(color: scheme.error, width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              leading,
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The round grey calendar icon on the date chip.
class CalendarDot extends StatelessWidget {
  const CalendarDot({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: scheme.outlineVariant,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.calendar_today_outlined,
        size: 16,
        color: scheme.onSurface,
      ),
    );
  }
}

/// One of a transfer's two account cards ("From", "To").
class AccountCard extends StatelessWidget {
  const AccountCard({
    required this.role,
    required this.account,
    required this.onTap,
    this.problem = false,
    super.key,
  });

  final String role;
  final Account? account;
  final VoidCallback onTap;

  /// Outlined in red: the account a blocked save would leave short.
  final bool problem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final account = this.account;
    // Flutter: MergeSemantics reads "From, BCA, button" as one item.
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          FieldLabel(role),
          Material(
            color: scheme.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: problem
                  ? BorderSide(color: scheme.error, width: 2)
                  : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 96,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (account != null)
                        AccountBadge(account: account, size: 34, radius: 12)
                      else
                        const SizedBox(height: 34),
                      Text(
                        account?.name ?? 'Choose',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens a sheet listing [accounts]; returns the id picked, or null.
Future<int?> showAccountPicker(
  BuildContext context, {
  required String title,
  required List<Account> accounts,
  required int? selectedId,
}) {
  // Flutter: showModalBottomSheet slides a panel up over the screen and
  // returns a Future that completes with the value passed to
  // `Navigator.pop`, like awaiting a dialog's result.
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final account in accounts)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: AccountBadge(account: account, size: 36),
              title: Text(account.name),
              trailing: account.id == selectedId
                  ? const Icon(Icons.check_rounded)
                  : null,
              selected: account.id == selectedId,
              onTap: () => Navigator.of(context).pop(account.id),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
