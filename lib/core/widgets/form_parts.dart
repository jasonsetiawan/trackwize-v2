import 'package:flutter/material.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/transactions/presentation/widgets/entry_form_parts.dart';

// Pieces shared by the account form (M5a) and the category form (M5b).
// They were private to the account form until a second form needed them.

/// A pill-shaped text field, as on the entry form.
InputDecoration pillDecoration(
  BuildContext context, {
  String? hint,
  String? prefix,
}) {
  final scheme = Theme.of(context).colorScheme;
  final pill = OutlineInputBorder(
    borderRadius: BorderRadius.circular(26),
    borderSide: BorderSide.none,
  );
  return InputDecoration(
    hintText: hint,
    prefixText: prefix,
    prefixStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    ),
    filled: true,
    fillColor: scheme.surfaceContainer,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
    border: pill,
    enabledBorder: pill,
    focusedBorder: pill.copyWith(borderSide: BorderSide(color: scheme.outline)),
  );
}

/// A label, the field, then its error or help text.
class FormSection extends StatelessWidget {
  const FormSection({
    required this.label,
    required this.child,
    this.error,
    this.help,
    super.key,
  });

  final String label;
  final Widget child;
  final String? error;
  final String? help;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        FieldLabel(label),
        child,
        if (error case final error?) FieldError(error),
        if (help case final help?)
          Text(
            help,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// A tappable pill or tile that inverts when [selected], announced by
/// TalkBack as one choice of a group.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    required this.selected,
    required this.onTap,
    required this.height,
    required this.shape,
    required this.builder,
    this.label,
    super.key,
  });

  final bool selected;
  final VoidCallback onTap;
  final double height;
  final ShapeBorder shape;

  /// What TalkBack reads when the content is only an icon.
  final String? label;

  /// Builds the content in the foreground colour; `bold` when selected.
  final Widget Function(Color foreground, bool bold) builder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Flutter: Semantics(selected:) tells TalkBack which choice is picked;
    // `inMutuallyExclusiveGroup` says only one can be, like radio buttons.
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      label: label,
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainer,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Center(
              child: builder(
                selected ? scheme.onPrimary : scheme.onSurface,
                selected,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [icons] six per row, each keyed `icon-<key>`; the picked one inverted.
class IconChoiceGrid extends StatelessWidget {
  const IconChoiceGrid({
    required this.icons,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<({String key, String name})> icons;
  final String selected;
  final ValueChanged<String> onSelected;

  static const _perRow = 6;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      children: [
        for (var i = 0; i < icons.length; i += _perRow)
          Row(
            spacing: 8,
            children: [
              for (final icon in icons.skip(i).take(_perRow))
                Expanded(
                  child: ChoiceTile(
                    key: ValueKey('icon-${icon.key}'),
                    label: icon.name,
                    selected: icon.key == selected,
                    onTap: () => onSelected(icon.key),
                    height: 48,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    builder: (fg, _) =>
                        Icon(iconFor(icon.key), size: 22, color: fg),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// [colors] as round swatches, five per row, each keyed `color-<name>`; the
/// picked one ringed and ticked in [checkColor].
class ColorChoiceGrid extends StatelessWidget {
  const ColorChoiceGrid({
    required this.colors,
    required this.selected,
    required this.onSelected,
    required this.checkColor,
    super.key,
  });

  final List<({int value, String name})> colors;
  final int selected;
  final ValueChanged<int> onSelected;

  /// The tick's colour: white on the accounts' dark swatches, black on the
  /// categories' light ones.
  final Color checkColor;

  static const _perRow = 5;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      spacing: 10,
      children: [
        for (var i = 0; i < colors.length; i += _perRow)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final c in colors.skip(i).take(_perRow))
                Semantics(
                  key: ValueKey('color-${c.name}'),
                  selected: c.value == selected,
                  inMutuallyExclusiveGroup: true,
                  button: true,
                  label: c.name,
                  child: InkWell(
                    onTap: () => onSelected(c.value),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 52,
                      height: 52,
                      // The ring: a gap in the background colour, then a
                      // line in the text colour, around the swatch.
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: c.value == selected
                            ? Border.all(color: scheme.onSurface, width: 2)
                            : null,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Color(c.value),
                          shape: BoxShape.circle,
                        ),
                        child: c.value == selected
                            ? Icon(
                                Icons.check_rounded,
                                size: 22,
                                color: checkColor,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
