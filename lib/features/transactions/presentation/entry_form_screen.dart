import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/formatting/amount_input.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/core/widgets/problem_snack_bar.dart';
import 'package:trackwize/features/accounts/domain/balance_rule.dart';
import 'package:trackwize/features/accounts/presentation/account_providers.dart';
import 'package:trackwize/features/accounts/presentation/widgets/account_badge.dart';
import 'package:trackwize/features/categories/presentation/category_providers.dart';
import 'package:trackwize/features/transactions/data/entry_deleter.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transactions/presentation/entry_form_providers.dart';
import 'package:trackwize/features/transactions/presentation/transaction_providers.dart';
import 'package:trackwize/features/transactions/presentation/widgets/delete_sheet.dart';
import 'package:trackwize/features/transactions/presentation/widgets/entry_form_parts.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

/// The Save button's area at the bottom: padding 12 + button 58 + 24.
const _saveBarHeight = 94.0;

/// Add an expense, income or transfer, or edit one ([editing]).
///
/// Loads the starting values, then shows the form.
class EntryFormScreen extends ConsumerWidget {
  const EntryFormScreen({this.editing, super.key});

  /// The entry to edit, or null for a new one.
  final EntryRef? editing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = ref.watch(entryFormStartProvider(editing));
    return switch (start) {
      AsyncData(value: final values?) => _EntryForm(
        editing: editing,
        initial: values,
      ),
      AsyncData() || AsyncError() => const _Missing(),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

// Flutter: a StatefulWidget keeps state that lives as long as the widget is
// on screen: here, what you've typed and picked so far. The widget itself
// is immutable configuration; the mutable part lives in its `State` object,
// and `setState` tells Flutter to rebuild with the new values.
// ConsumerStatefulWidget is the same plus `ref` for Riverpod.
class _EntryForm extends ConsumerStatefulWidget {
  const _EntryForm({required this.editing, required this.initial});

  final EntryRef? editing;
  final EntryValues initial;

  @override
  ConsumerState<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends ConsumerState<_EntryForm> {
  // Flutter: a TextEditingController owns a text field's text and cursor.
  // `late` fields here are built on first use, when `widget` is available.
  late final _amount = TextEditingController(
    text: formatAmountInput(widget.initial.amount),
  );
  late final _note = TextEditingController(text: widget.initial.note);
  late final _fee = TextEditingController(
    text: formatAmountInput(widget.initial.fee),
  );

  late EntryMode _mode = widget.initial.mode;
  late int? _categoryId = widget.initial.categoryId;
  late int? _accountId = widget.initial.accountId;
  late int? _fromAccountId = widget.initial.fromAccountId;
  late int? _toAccountId = widget.initial.toAccountId;
  late DateTime _occurredAt = widget.initial.occurredAt;

  // Flutter: a FocusNode lets code move the keyboard focus, like
  // `element.focus()` on the web. Owned here, so disposed here.
  final _amountFocus = FocusNode();

  // Flutter: a GlobalKey names one widget on screen, so code can find
  // where it is (here, to scroll it into view). Use them sparingly; most
  // widgets never need one.
  final _amountKey = GlobalKey();
  final _categoryKey = GlobalKey();
  final _accountsKey = GlobalKey();

  EntryErrors _errors = EntryErrors.none;

  /// A save blocked by the balance rule (M5a): the message under the
  /// amount, and the account outlined in red. Cleared by any change.
  String? _balanceError;
  int? _balanceAccountId;

  /// After the first Save, errors update as you fix them.
  bool _triedToSave = false;
  bool _saving = false;

  bool get _isNew => widget.editing == null;

  @override
  void initState() {
    super.initState();
    _amount.addListener(_revalidate);
  }

  // Flutter: `dispose` is the destructor. Controllers hold resources and
  // listeners, so whoever creates them must dispose them (no GC finaliser
  // does it for you).
  @override
  void dispose() {
    _amount.dispose();
    _amountFocus.dispose();
    _note.dispose();
    _fee.dispose();
    super.dispose();
  }

  EntryErrors _validate() => validateEntry(
    mode: _mode,
    amount: parseAmountInput(_amount.text),
    categoryId: _categoryId,
    accountId: _accountId,
    fromAccountId: _fromAccountId,
    toAccountId: _toAccountId,
  );

  void _revalidate() {
    if (!_triedToSave) return;
    setState(() {
      _errors = _validate();
      _balanceError = null;
      _balanceAccountId = null;
    });
  }

  /// Changes some state, then refreshes the error messages.
  void _change(VoidCallback change) {
    setState(change);
    _revalidate();
  }

  /// Which modes the switch allows: all for a new entry; when editing, a
  /// transaction stays a transaction and a transfer stays a transfer.
  Set<EntryMode> get _allowedModes => switch (widget.editing?.type) {
    null => EntryMode.values.toSet(),
    EntryType.transaction => {EntryMode.expense, EntryMode.income},
    EntryType.transfer => {EntryMode.transfer},
  };

  void _setMode(EntryMode mode) {
    if (mode == _mode) return;
    _change(() {
      _mode = mode;
      // Expense and income have different categories.
      _categoryId = null;
    });
  }

  Future<void> _pickDate() async {
    final today = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year + 1, 12, 31),
    );
    // Flutter: after an `await`, the screen may have been closed. `mounted`
    // says whether this State is still on screen; using `context` or
    // `setState` when it isn't is an error.
    if (picked == null || !mounted) return;
    // Keep the time of day, so entries on the same day stay in order.
    setState(
      () => _occurredAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _occurredAt.hour,
        _occurredAt.minute,
        _occurredAt.second,
      ),
    );
  }

  Future<void> _pickAccount(
    String title,
    int? current,
    void Function(int id) apply,
  ) async {
    // Watched in `build`, so it has loaded by the time you tap.
    final accounts = ref.read(activeAccountsProvider).value ?? const [];
    final picked = await showAccountPicker(
      context,
      title: title,
      accounts: accounts,
      selectedId: current,
    );
    if (picked == null || !mounted) return;
    _change(() => apply(picked));
  }

  /// A transfer side picked; picking the other side's account swaps them.
  void _setTransferAccounts(int picked, {required bool forFrom}) {
    final next = pickTransferAccount(
      from: _fromAccountId,
      to: _toAccountId,
      picked: picked,
      forFrom: forFrom,
    );
    _fromAccountId = next.from;
    _toAccountId = next.to;
  }

  /// Reverses the transfer's direction; the amount and fee stay.
  void _swapTransferAccounts() => _change(() {
    final from = _fromAccountId;
    _fromAccountId = _toAccountId;
    _toAccountId = from;
  });

  Future<void> _save() async {
    final errors = _validate();
    setState(() {
      _triedToSave = true;
      _errors = errors;
    });
    if (!errors.isEmpty) {
      _showProblems(errors);
      _showFirstProblem(errors);
      return;
    }
    if (_saving) return;

    setState(() => _saving = true);
    final amount = parseAmountInput(_amount.text);
    try {
      await _write(amount);
    } on InsufficientBalanceException catch (e) {
      // The save would leave an account below Rp 0 and was undone (D24:
      // the snack bar, plus the message under the amount).
      if (!mounted) return;
      final s = e.shortfall;
      setState(() {
        _saving = false;
        _balanceError = e.message;
        _balanceAccountId = s.accountId;
      });
      // When the short account is the one paying, say what it can cover.
      final transfer = _mode == EntryMode.transfer;
      final payer = switch (_mode) {
        EntryMode.expense => _accountId,
        EntryMode.transfer => _fromAccountId,
        EntryMode.income => null,
      };
      final spent = amount + (transfer ? parseAmountInput(_fee.text) : 0);
      showProblemSnackBar(
        context,
        s.accountId == payer ? shortfallHint(s, spent: spent) : e.message,
        bottom: _saveBarHeight,
      );
      return;
    } on ValidationException catch (e) {
      // The repository caught something the form didn't (e.g. the entry
      // was deleted meanwhile). Its message is written for the user.
      if (!mounted) return;
      setState(() => _saving = false);
      showProblemSnackBar(context, e.message, bottom: _saveBarHeight);
      return;
    }
    if (!mounted) return;
    // Show the month the entry landed in, then close the form.
    ref.read(selectedMonthProvider.notifier).show(Month.of(_occurredAt));
    context.pop();
  }

  /// Pops up a message above the Save button naming what's missing.
  void _showProblems(EntryErrors errors) =>
      showProblemSnackBar(context, errors.summary, bottom: _saveBarHeight);

  /// Scrolls to the first section with a problem, top to bottom. A missing
  /// amount also gets the keyboard; otherwise the keyboard closes, so it
  /// doesn't cover the section.
  void _showFirstProblem(EntryErrors errors) {
    final GlobalKey target;
    if (errors.amount != null) {
      _amountFocus.requestFocus();
      target = _amountKey;
    } else {
      FocusScope.of(context).unfocus();
      target = errors.category != null ? _categoryKey : _accountsKey;
    }
    // Flutter: the error messages appear on the next frame, so wait for it
    // before measuring where the section is.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final section = target.currentContext;
      if (section == null || !section.mounted) return;
      if (_fullyVisible(section)) return;
      // Flutter: ensureVisible scrolls the nearest scroll view just enough
      // to show the widget; alignment 0.1 puts it near the top.
      Scrollable.ensureVisible(
        section,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: 0.1,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
      );
    });
  }

  /// Whether [section] is already wholly inside its scroll view.
  static bool _fullyVisible(BuildContext section) {
    // Flutter: a RenderBox is the laid-out box behind a widget, with its
    // size and position. `localToGlobal` with an ancestor gives the
    // section's offset inside the scroll view's box.
    final box = section.findRenderObject()! as RenderBox;
    final viewport =
        Scrollable.of(section).context.findRenderObject()! as RenderBox;
    final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
    return top >= 0 && top + box.size.height <= viewport.size.height;
  }

  Future<void> _write(int amount) async {
    final id = widget.editing?.id;
    if (_mode == EntryMode.transfer) {
      final transfers = ref.read(transferRepositoryProvider);
      final fee = parseAmountInput(_fee.text);
      if (id == null) {
        await transfers.add(
          amount: amount,
          fee: fee,
          fromAccountId: _fromAccountId!,
          toAccountId: _toAccountId!,
          occurredAt: _occurredAt,
          note: _note.text,
        );
      } else {
        await transfers.update(
          id,
          amount: amount,
          fee: fee,
          fromAccountId: _fromAccountId!,
          toAccountId: _toAccountId!,
          occurredAt: _occurredAt,
          note: _note.text,
        );
      }
      return;
    }

    final transactions = ref.read(transactionRepositoryProvider);
    if (id == null) {
      await transactions.add(
        amount: amount,
        accountId: _accountId!,
        categoryId: _categoryId!,
        occurredAt: _occurredAt,
        note: _note.text,
      );
    } else {
      await transactions.update(
        id,
        amount: amount,
        accountId: _accountId!,
        categoryId: _categoryId!,
        occurredAt: _occurredAt,
        note: _note.text,
      );
    }
  }

  /// Asks, then deletes the saved entry and closes the form.
  Future<void> _delete() async {
    final editing = widget.editing!;
    final saved = widget.initial;
    // The sheet describes the entry as saved, not as edited so far.
    final accounts = ref.read(allAccountsProvider).value ?? const [];
    final categories = ref.read(allCategoriesProvider).value ?? const [];
    String? accountName(int? id) =>
        accounts.where((a) => a.id == id).firstOrNull?.name;
    final summary = deleteSummary(
      mode: saved.mode,
      amount: saved.amount,
      note: saved.note,
      occurredAt: saved.occurredAt,
      today: ref.read(clockProvider)(),
      categoryName: categories
          .where((c) => c.id == saved.categoryId)
          .firstOrNull
          ?.name,
      accountName: accountName(saved.accountId),
      fromName: accountName(saved.fromAccountId),
      toName: accountName(saved.toAccountId),
      fee: saved.fee,
    );

    // Which accounts deleting it would push below Rp 0: warned, not blocked.
    final shortfalls = await ref.read(entryDeleterProvider).shortfalls([
      editing,
    ]);
    if (!mounted) return;
    final confirmed = await showDeleteSheet(
      context,
      title: summary.title,
      body: summary.body,
      warnings: [for (final s in shortfalls) shortfallWarning(s)],
    );
    if (!confirmed || !mounted) return;

    try {
      switch (editing.type) {
        case EntryType.transaction:
          await ref.read(transactionRepositoryProvider).delete(editing.id);
        case EntryType.transfer:
          // Deletes the transfer's fee expense with it (D16).
          await ref.read(transferRepositoryProvider).delete(editing.id);
      }
    } on ValidationException catch (e) {
      if (!mounted) return;
      showProblemSnackBar(context, e.message, bottom: _saveBarHeight);
      return;
    }
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Flutter (Riverpod 3): a stream provider only runs while something
    // watches it, so the picker's list is watched here, ready for a tap.
    ref
      ..watch(activeAccountsProvider)
      // Names for the delete sheet.
      ..watch(allCategoriesProvider);
    // All accounts, archived too, to name the ones an old entry used.
    final accounts = ref.watch(allAccountsProvider).value ?? const [];
    Account? account(int? id) => accounts.where((a) => a.id == id).firstOrNull;
    final today = ref.watch(clockProvider)();
    final transfer = _mode == EntryMode.transfer;

    final heading = _isNew ? 'New entry' : 'Edit ${_mode.label.toLowerCase()}';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(title: heading, onDelete: _isNew ? null : _delete),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 22,
                  children: [
                    ModeSwitch(
                      mode: _mode,
                      enabled: _allowedModes,
                      onChanged: _setMode,
                    ),
                    _AmountField(
                      key: _amountKey,
                      controller: _amount,
                      focusNode: _amountFocus,
                      autofocus: _isNew,
                      error: _errors.amount ?? _balanceError,
                    ),
                    _DescriptionField(controller: _note),
                    if (transfer) ...[
                      _TransferAccounts(
                        key: _accountsKey,
                        from: account(_fromAccountId),
                        to: account(_toAccountId),
                        short: _balanceAccountId,
                        error: _errors.accounts,
                        onPickFrom: () => _pickAccount(
                          'From account',
                          _fromAccountId,
                          (id) => _setTransferAccounts(id, forFrom: true),
                        ),
                        onPickTo: () => _pickAccount(
                          'To account',
                          _toAccountId,
                          (id) => _setTransferAccounts(id, forFrom: false),
                        ),
                        onSwap: _swapTransferAccounts,
                      ),
                      _FeeField(
                        controller: _fee,
                        fromName: account(_fromAccountId)?.name,
                      ),
                    ] else
                      _CategoryPicker(
                        key: _categoryKey,
                        kind: _mode.categoryKind!,
                        selectedId: _categoryId,
                        error: _errors.category,
                        onSelected: (id) => _change(() => _categoryId = id),
                      ),
                    Column(
                      // Scrolled to when an expense or income has no
                      // account (a transfer's cards have this key instead).
                      key: transfer ? null : _accountsKey,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (!transfer)
                              PillChip(
                                key: const ValueKey('account-chip'),
                                problem:
                                    _balanceAccountId != null &&
                                    _balanceAccountId == _accountId,
                                leading: switch (account(_accountId)) {
                                  final a? => AccountBadge(account: a),
                                  null => const Icon(
                                    Icons.account_balance_wallet_outlined,
                                  ),
                                },
                                label: account(_accountId)?.name ?? 'Account',
                                onTap: () => _pickAccount(
                                  'Account',
                                  _accountId,
                                  (id) => _accountId = id,
                                ),
                              ),
                            PillChip(
                              key: const ValueKey('date-chip'),
                              leading: const CalendarDot(),
                              label: formatDateChip(_occurredAt, today: today),
                              onTap: _pickDate,
                            ),
                          ],
                        ),
                        if (!transfer && _errors.accounts != null)
                          FieldError(_errors.accounts!),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(58),
                  shape: const StadiumBorder(),
                  textStyle: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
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

/// Close (×) on the left, the title in the middle.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, this.onDelete});

  final String title;

  /// Shows a red trash button on the right (editing only).
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        spacing: 8,
        children: [
          IconButton(
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
              fixedSize: const Size.square(44),
            ),
            tooltip: 'Close',
            // Flutter (go_router): `pop` returns to the screen below, the
            // tab that opened the form.
            onPressed: () => context.pop(),
            icon: const Icon(Icons.close_rounded),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (onDelete case final onDelete?)
            IconButton(
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                foregroundColor: Theme.of(context).colorScheme.error,
                fixedSize: const Size.square(44),
              ),
              tooltip: 'Delete',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded),
            )
          else
            // Balances the close button, so the title stays centred.
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

/// The large centred amount.
class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.controller,
    super.key,
    required this.focusNode,
    required this.autofocus,
    required this.error,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool autofocus;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = scheme.onSurfaceVariant;
    return Column(
      spacing: 10,
      children: [
        const FieldLabel('Amount'),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 6,
          children: [
            Text(
              'Rp',
              style: text.headlineSmall?.copyWith(
                color: muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            // Flutter: a TextField fills all the width it's given. In a Row
            // that is unbounded, so IntrinsicWidth sizes it to its text
            // instead, which keeps "Rp" next to the digits as they grow.
            Flexible(
              child: IntrinsicWidth(
                child: TextField(
                  key: const ValueKey('amount'),
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: autofocus,
                  keyboardType: TextInputType.number,
                  inputFormatters: [AmountInputFormatter()],
                  style: text.displayMedium,
                  decoration: InputDecoration.collapsed(
                    hintText: '0',
                    hintStyle: text.displayMedium?.copyWith(color: muted),
                  ),
                ),
              ),
            ),
          ],
        ),
        Container(
          width: 64,
          height: 4,
          decoration: BoxDecoration(
            color: error == null ? scheme.primary : scheme.error,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        if (error != null) FieldError(error!),
      ],
    );
  }
}

/// A pill-shaped text field, as used for Description and Fee.
InputDecoration _pillDecoration(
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
    prefixStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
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

class _DescriptionField extends StatelessWidget {
  const _DescriptionField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const FieldLabel('Description'),
        TextField(
          key: const ValueKey('description'),
          controller: controller,
          textCapitalization: TextCapitalization.sentences,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          decoration: _pillDecoration(
            context,
            hint: 'What was it for? (optional)',
          ),
        ),
      ],
    );
  }
}

class _CategoryPicker extends ConsumerWidget {
  const _CategoryPicker({
    required this.kind,
    super.key,
    required this.selectedId,
    required this.error,
    required this.onSelected,
  });

  final CategoryKind kind;
  final int? selectedId;
  final String? error;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider(kind)).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const FieldLabel('Category'),
        CategoryGrid(
          categories: categories,
          selectedId: selectedId,
          onSelected: onSelected,
        ),
        if (error != null) FieldError(error!),
      ],
    );
  }
}

class _TransferAccounts extends StatelessWidget {
  const _TransferAccounts({
    required this.from,
    super.key,
    required this.to,
    required this.short,
    required this.error,
    required this.onPickFrom,
    required this.onPickTo,
    required this.onSwap,
  });

  final Account? from;
  final Account? to;

  /// The account a blocked save would leave below Rp 0, outlined in red.
  final int? short;
  final String? error;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;

  /// Reverses the transfer: From becomes To and To becomes From.
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        // Flutter: a Stack paints its children on top of each other, the
        // last one on top. The swap button sits over the gap between the
        // cards, so they keep their full width.
        Stack(
          alignment: Alignment.center,
          children: [
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: AccountCard(
                    key: const ValueKey('from-account'),
                    role: 'From',
                    account: from,
                    problem: short != null && short == from?.id,
                    onTap: onPickFrom,
                  ),
                ),
                Expanded(
                  child: AccountCard(
                    key: const ValueKey('to-account'),
                    role: 'To',
                    account: to,
                    problem: short != null && short == to?.id,
                    onTap: onPickTo,
                  ),
                ),
              ],
            ),
            // A ring in the page colour, so the button looks cut out of
            // the cards' edges.
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 4),
              ),
              child: IconButton.filledTonal(
                key: const ValueKey('swap-accounts'),
                tooltip: 'Swap From and To',
                onPressed: onSwap,
                icon: const Icon(Icons.swap_horiz_rounded),
              ),
            ),
          ],
        ),
        if (error != null) FieldError(error!),
      ],
    );
  }
}

class _FeeField extends StatelessWidget {
  const _FeeField({required this.controller, required this.fromName});

  final TextEditingController controller;
  final String? fromName;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const FieldLabel('Fee (optional)'),
        TextField(
          key: const ValueKey('fee'),
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [AmountInputFormatter()],
          style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          decoration: _pillDecoration(context, hint: '0', prefix: 'Rp '),
        ),
        Text(
          'Saved as a Fees expense from ${fromName ?? 'the From account'}, '
          'shown inside the transfer.',
          style: text.bodySmall?.copyWith(
            height: 1.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Shown when the entry to edit no longer exists.
class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _TopBar(title: ''),
            Expanded(
              child: Center(
                child: Text(
                  'This entry no longer exists.',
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
