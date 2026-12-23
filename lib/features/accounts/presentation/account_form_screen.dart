import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/formatting/amount_input.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/core/widgets/problem_snack_bar.dart';
import 'package:trackwize/core/widgets/screen_top_bar.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/accounts/domain/account_balance.dart';
import 'package:trackwize/features/accounts/domain/account_form.dart';
import 'package:trackwize/features/accounts/domain/account_style.dart';
import 'package:trackwize/features/accounts/domain/balance_rule.dart';
import 'package:trackwize/features/accounts/presentation/account_providers.dart';
import 'package:trackwize/features/accounts/presentation/widgets/account_badge.dart';
import 'package:trackwize/features/transactions/presentation/widgets/delete_sheet.dart';
import 'package:trackwize/features/transactions/presentation/widgets/entry_form_parts.dart';

/// The Save button's area at the bottom: padding 12 + button 58 + 24.
const _saveBarHeight = 94.0;

/// Add an account, or edit account [accountId] (name, type, opening
/// balance, icon, colour), and archive it from the top-right button.
class AccountFormScreen extends ConsumerWidget {
  const AccountFormScreen({this.accountId, super.key});

  /// The account to edit, or null for a new one.
  final int? accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = accountId;
    if (id == null) return const _AccountForm(editing: null);
    final balances = ref.watch(allAccountBalancesProvider);
    return switch (balances) {
      AsyncData(:final value) => switch (value
          .where((b) => b.account.id == id)
          .firstOrNull) {
        final item? => _AccountForm(editing: item),
        null => const _Missing(),
      },
      AsyncError() => const _Missing(),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm({required this.editing});

  /// The saved account and its balance, or null for a new account. Only
  /// its starting values are used: what's typed isn't replaced when the
  /// balance changes in the background.
  final AccountBalance? editing;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  Account? get _saved => widget.editing?.account;

  late final _name = TextEditingController(text: _saved?.name ?? '');
  late final _amount = TextEditingController(
    text: formatAmountInput(openingFieldAmount(_saved?.openingBalance ?? 0)),
  );
  final _nameFocus = FocusNode();
  final _amountFocus = FocusNode();

  /// A saved account's starting amount can't be typed into until the
  /// owner confirms the change (see [openingUnlockSummary]).
  late bool _openingLocked = _saved != null;

  late AccountType _type = _saved?.type ?? AccountType.cash;
  late AccountLook _look = switch (_saved) {
    final a? => AccountLook.of(a),
    null => AccountLook.forType(AccountType.cash),
  };

  String? _nameError;

  /// A blocked save's message (D24), under the field that caused it.
  String? _typeError;
  String? _amountError;

  bool _triedToSave = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The preview at the top shows the name as it's typed.
    _name.addListener(_onNameChanged);
    _amount.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _nameFocus.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  void _onNameChanged() => setState(() {
    if (_triedToSave) _nameError = _checkName();
  });

  /// The help text repeats the amount ("It shows as -Rp 1.200.000"), and
  /// a blocked save's message goes once the amount changes.
  void _onAmountChanged() => setState(() => _amountError = _typeError = null);

  void _setType(AccountType type) => setState(() {
    _type = type;
    _look = _look.withType(type);
    _amountError = _typeError = null;
  });

  /// The name's problem, if any: blank, or another account's name.
  String? _checkName() {
    final problem = validateAccountName(_name.text);
    if (problem != null) return problem;
    final name = _name.text.trim();
    final others = ref.read(allAccountsProvider).value ?? const [];
    final taken = others.any((a) => a.name == name && a.id != _saved?.id);
    return taken ? 'You already have an account named "$name".' : null;
  }

  Future<void> _save() async {
    final nameError = _checkName();
    setState(() {
      _triedToSave = true;
      _nameError = nameError;
    });
    if (nameError != null) {
      showProblemSnackBar(context, nameError, bottom: _saveBarHeight);
      _nameFocus.requestFocus();
      return;
    }
    if (_saving) return;

    setState(() => _saving = true);
    final repo = ref.read(accountRepositoryProvider);
    final opening = openingBalanceFor(_type, parseAmountInput(_amount.text));
    try {
      if (_saved case final saved?) {
        await repo.update(
          saved.id,
          name: _name.text,
          type: _type,
          openingBalance: opening,
          iconKey: _look.iconKey,
          colorValue: _look.colorValue,
        );
      } else {
        await repo.add(
          name: _name.text,
          type: _type,
          openingBalance: opening,
          iconKey: _look.iconKey,
          colorValue: _look.colorValue,
        );
      }
    } on InsufficientBalanceException catch (e) {
      if (!mounted) return;
      // A card still owed that became another type: the type is at fault.
      // Otherwise it's the lowered opening balance.
      final typeChanged =
          _saved?.type.mayGoNegative == true && !_type.mayGoNegative;
      setState(() {
        _saving = false;
        if (typeChanged) {
          _typeError = e.message;
        } else {
          _amountError = e.message;
        }
      });
      showProblemSnackBar(
        context,
        typeChanged
            ? 'Pay off the card first, then change its type.'
            : 'Entries already spend more than that. Raise the opening '
                  'balance.',
        bottom: _saveBarHeight,
      );
      return;
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showProblemSnackBar(context, e.message, bottom: _saveBarHeight);
      return;
    }
    if (!mounted) return;
    context.pop();
  }

  /// Asks before the starting amount can be changed, then puts the cursor
  /// in it.
  Future<void> _unlockOpening() async {
    final summary = openingUnlockSummary(widget.editing!);
    final confirmed = await showConfirmSheet(
      context,
      title: summary.title,
      body: summary.body,
      confirmLabel: 'Change',
      icon: Icons.edit_outlined,
    );
    if (!confirmed || !mounted) return;
    setState(() => _openingLocked = false);
    _amountFocus.requestFocus();
  }

  Future<void> _archive() async {
    final item = widget.editing!;
    final summary = archiveSummary(item);
    final confirmed = await showConfirmSheet(
      context,
      title: summary.title,
      body: summary.body,
      confirmLabel: 'Archive',
      icon: Icons.archive_outlined,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(accountRepositoryProvider)
          .setArchived(item.account.id, archived: true);
    } on ValidationException catch (e) {
      if (mounted) {
        showProblemSnackBar(context, e.message, bottom: _saveBarHeight);
      }
      return;
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Flutter (Riverpod 3): watched so the name check has the list ready.
    ref.watch(allAccountsProvider);
    final editing = widget.editing;
    final canArchive = editing != null && !editing.account.isArchived;
    final field = openingFieldText(_type, parseAmountInput(_amount.text));
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final name = _name.text.trim();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenTopBar(
              title: editing == null ? 'New account' : 'Edit account',
              close: true,
              action: canArchive
                  ? RoundIconButton(
                      key: const ValueKey('archive-account'),
                      icon: Icons.archive_outlined,
                      tooltip: 'Archive account',
                      onPressed: _archive,
                    )
                  : null,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 22,
                  children: [
                    // The preview repeats what the fields below say.
                    ExcludeSemantics(
                      child: Column(
                        spacing: 10,
                        children: [
                          AccountBadge.look(
                            key: const ValueKey('preview-badge'),
                            iconKey: _look.iconKey,
                            colorValue: _look.colorValue,
                            size: 72,
                            radius: 24,
                          ),
                          Text.rich(
                            TextSpan(
                              text: name.isEmpty ? 'New account' : name,
                              children: [
                                TextSpan(
                                  text: ' · ${_type.label}',
                                  style: TextStyle(
                                    color: muted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            style: text.titleMedium,
                          ),
                        ],
                      ),
                    ),
                    _Section(
                      label: 'Name',
                      error: _nameError,
                      child: TextField(
                        key: const ValueKey('account-name'),
                        controller: _name,
                        focusNode: _nameFocus,
                        autofocus: editing == null,
                        textCapitalization: TextCapitalization.words,
                        style: text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: _pill(context, hint: 'e.g. Mandiri'),
                      ),
                    ),
                    _Section(
                      label: 'Type',
                      error: _typeError,
                      child: _TypePills(type: _type, onChanged: _setType),
                    ),
                    _Section(
                      label: field.label,
                      error: _amountError,
                      help: field.help,
                      child: TextField(
                        key: const ValueKey('opening-balance'),
                        controller: _amount,
                        focusNode: _amountFocus,
                        // Flutter: readOnly keeps the field tappable (onTap
                        // still fires) but brings up no keyboard; `enabled:
                        // false` would ignore taps and grey it out.
                        readOnly: _openingLocked,
                        onTap: _openingLocked ? _unlockOpening : null,
                        keyboardType: TextInputType.number,
                        inputFormatters: [AmountInputFormatter()],
                        style: text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: _openingLocked ? muted : null,
                        ),
                        decoration: _pill(context, hint: '0', prefix: 'Rp ')
                            .copyWith(
                              suffixIcon: _openingLocked
                                  ? Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: TextButton.icon(
                                        key: const ValueKey('change-opening'),
                                        onPressed: _unlockOpening,
                                        icon: const Icon(
                                          Icons.lock_outline,
                                          size: 18,
                                        ),
                                        label: const Text('Change'),
                                      ),
                                    )
                                  : null,
                            ),
                      ),
                    ),
                    _Section(
                      label: 'Icon',
                      child: _IconGrid(
                        selected: _look.iconKey,
                        onSelected: (key) =>
                            setState(() => _look = _look.withIcon(key)),
                      ),
                    ),
                    _Section(
                      label: 'Colour',
                      child: _ColorGrid(
                        selected: _look.colorValue,
                        onSelected: (value) =>
                            setState(() => _look = _look.withColor(value)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: FilledButton(
                key: const ValueKey('save-account'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(58),
                  shape: const StadiumBorder(),
                  textStyle: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: _saving ? null : _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A pill-shaped text field, as on the entry form.
InputDecoration _pill(BuildContext context, {String? hint, String? prefix}) {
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
class _Section extends StatelessWidget {
  const _Section({
    required this.label,
    required this.child,
    this.error,
    this.help,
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

/// The types as pills, two per row; the picked one inverted.
class _TypePills extends StatelessWidget {
  const _TypePills({required this.type, required this.onChanged});

  final AccountType type;
  final ValueChanged<AccountType> onChanged;

  @override
  Widget build(BuildContext context) {
    const types = AccountType.values;
    return Column(
      spacing: 8,
      children: [
        for (var i = 0; i < types.length; i += 2)
          Row(
            spacing: 8,
            children: [
              for (final t in types.skip(i).take(2))
                Expanded(
                  child: _Choice(
                    key: ValueKey('type-${t.name}'),
                    selected: t == type,
                    onTap: () => onChanged(t),
                    height: 48,
                    shape: const StadiumBorder(),
                    builder: (fg, bold) => Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(iconFor(t.defaultIconKey), size: 18, color: fg),
                        Flexible(
                          child: Text(
                            t.label,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: fg,
                                  fontWeight: bold
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // An odd last pill keeps half the width, like the others.
              if (i + 1 == types.length) const Spacer(),
            ],
          ),
      ],
    );
  }
}

/// The icons, six per row.
class _IconGrid extends StatelessWidget {
  const _IconGrid({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  static const _perRow = 6;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      children: [
        for (var i = 0; i < accountIcons.length; i += _perRow)
          Row(
            spacing: 8,
            children: [
              for (final icon in accountIcons.skip(i).take(_perRow))
                Expanded(
                  child: _Choice(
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

/// A tappable pill or tile that inverts when [selected], announced by
/// TalkBack as one choice of a group.
class _Choice extends StatelessWidget {
  const _Choice({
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

/// The colours as round swatches, five per row; the picked one ringed and
/// ticked.
class _ColorGrid extends StatelessWidget {
  const _ColorGrid({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _perRow = 5;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      spacing: 10,
      children: [
        for (var i = 0; i < accountColors.length; i += _perRow)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final c in accountColors.skip(i).take(_perRow))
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
                            ? const Icon(
                                Icons.check_rounded,
                                size: 22,
                                color: AppTheme.onAccount,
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

/// Shown when the account to edit no longer exists.
class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ScreenTopBar(title: '', close: true),
            Expanded(
              child: Center(
                child: Text(
                  'This account no longer exists.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
