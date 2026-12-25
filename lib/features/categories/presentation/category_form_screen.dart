import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/formatting/amount_input.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/core/widgets/form_parts.dart';
import 'package:trackwize/core/widgets/problem_snack_bar.dart';
import 'package:trackwize/core/widgets/screen_top_bar.dart';
import 'package:trackwize/features/budgets/data/budget_repository.dart';
import 'package:trackwize/features/budgets/presentation/budget_providers.dart';
import 'package:trackwize/features/categories/data/category_repository.dart';
import 'package:trackwize/features/categories/domain/category_form.dart';
import 'package:trackwize/features/categories/domain/category_style.dart';
import 'package:trackwize/features/categories/presentation/category_providers.dart';
import 'package:trackwize/features/transactions/presentation/widgets/delete_sheet.dart';

/// The Save button's area at the bottom: padding 12 + button 58 + 24.
const _saveBarHeight = 94.0;

/// Add a category, or edit category [categoryId]: name, icon, colour, and
/// for an expense category its monthly budget. Archived from the top-right
/// button (never Fees).
class CategoryFormScreen extends ConsumerWidget {
  const CategoryFormScreen({
    this.categoryId,
    this.newKind = CategoryKind.expense,
    super.key,
  });

  /// The category to edit, or null for a new one.
  final int? categoryId;

  /// A new category's starting kind (Settings opens it from either list).
  final CategoryKind newKind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = categoryId;
    final categories = ref.watch(allCategoriesProvider);
    final budgets = ref.watch(currentBudgetsProvider);
    // Flutter: the form starts once its starting values are known, so a
    // budget that loads a moment later can't overwrite what's typed.
    if (categories case AsyncError()) return const _Missing();
    if (!categories.hasValue || !budgets.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (id == null) return _CategoryForm(editing: null, newKind: newKind);
    final saved = categories.requireValue.where((c) => c.id == id).firstOrNull;
    if (saved == null) return const _Missing();
    return _CategoryForm(
      editing: saved,
      newKind: saved.kind,
      budget: budgets.requireValue[id],
    );
  }
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({
    required this.editing,
    required this.newKind,
    this.budget,
  });

  /// The saved category, or null for a new one.
  final Category? editing;
  final CategoryKind newKind;

  /// The saved category's budget this month, if any.
  final int? budget;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  Category? get _saved => widget.editing;

  late final _name = TextEditingController(text: _saved?.name ?? '');
  late final _budget = TextEditingController(
    text: switch (widget.budget) {
      final b? => formatAmountInput(b),
      null => '',
    },
  );
  final _nameFocus = FocusNode();

  late CategoryKind _kind = widget.newKind;
  late String _iconKey = _saved?.iconKey ?? categoryIcons.first.key;
  late int _colorValue = _saved?.colorValue ?? categoryColors.first.value;

  String? _nameError;
  bool _triedToSave = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The preview at the top shows the name as it's typed.
    _name.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _onNameChanged() => setState(() {
    if (_triedToSave) _nameError = _checkName();
  });

  /// The name's problem, if any: blank, or another category's name (of
  /// either kind: names are unique across both).
  String? _checkName() {
    final problem = validateCategoryName(_name.text);
    if (problem != null) return problem;
    final name = _name.text.trim();
    final others = ref.read(allCategoriesProvider).value ?? const [];
    final taken = others.any((c) => c.name == name && c.id != _saved?.id);
    return taken ? 'You already have a category named "$name".' : null;
  }

  /// The typed budget, or null when blank (or 0): no budget.
  int? get _typedBudget {
    final amount = parseAmountInput(_budget.text);
    return amount > 0 ? amount : null;
  }

  Month get _thisMonth => Month.of(ref.read(clockProvider)());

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
    final categories = ref.read(categoryRepositoryProvider);
    final budgets = ref.read(budgetRepositoryProvider);
    final budget = _kind == CategoryKind.expense ? _typedBudget : null;
    try {
      // Flutter (drift): one transaction around both writes, so a category
      // is never saved without the budget typed with it, or the other way
      // round. The repositories' own transactions nest inside this one.
      await ref.read(appDatabaseProvider).transaction(() async {
        final id = switch (_saved) {
          final saved? =>
            await categories
                .update(
                  saved.id,
                  name: _name.text,
                  iconKey: _iconKey,
                  colorValue: _colorValue,
                )
                .then((_) => saved.id),
          null => await categories.add(
            name: _name.text,
            kind: _kind,
            iconKey: _iconKey,
            colorValue: _colorValue,
          ),
        };
        if (_kind == CategoryKind.expense) {
          await budgets.setBudget(id, budget, from: _thisMonth);
        }
      });
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showProblemSnackBar(context, e.message, bottom: _saveBarHeight);
      return;
    }
    if (!mounted) return;
    context.pop();
  }

  Future<void> _archive() async {
    final category = _saved!;
    final entries = await ref
        .read(categoryRepositoryProvider)
        .countEntries(category.id);
    if (!mounted) return;
    final summary = categoryArchiveSummary(
      category,
      entries: entries,
      budget: widget.budget,
    );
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
          .read(categoryRepositoryProvider)
          .setArchived(category.id, archived: true);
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
    // Watched so the name check has the list ready.
    ref.watch(allCategoriesProvider);
    final saved = _saved;
    final isFees = saved?.systemKey == CategorySystemKey.fees;
    final canArchive = saved != null && !saved.isArchived && !isFees;
    final expense = _kind == CategoryKind.expense;
    final kindLabel = expense ? 'Expense' : 'Income';
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = scheme.onSurfaceVariant;
    final name = _name.text.trim();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenTopBar(
              title: saved == null ? 'New category' : 'Edit category',
              close: true,
              action: canArchive
                  ? RoundIconButton(
                      key: const ValueKey('archive-category'),
                      icon: Icons.archive_outlined,
                      tooltip: 'Archive category',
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
                          Container(
                            key: const ValueKey('preview-tile'),
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Icon(
                              iconFor(_iconKey),
                              size: 34,
                              color: AppTheme.categoryInk(
                                Color(_colorValue),
                                Theme.of(context).brightness,
                              ),
                            ),
                          ),
                          Text.rich(
                            TextSpan(
                              text: name.isEmpty ? 'New category' : name,
                              children: [
                                TextSpan(
                                  text: ' · $kindLabel',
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
                    FormSection(
                      label: 'Name',
                      error: _nameError,
                      child: TextField(
                        key: const ValueKey('category-name'),
                        controller: _name,
                        focusNode: _nameFocus,
                        autofocus: saved == null,
                        textCapitalization: TextCapitalization.sentences,
                        style: text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: pillDecoration(
                          context,
                          hint: expense ? 'e.g. Coffee' : 'e.g. Freelance',
                        ),
                      ),
                    ),
                    if (saved == null)
                      FormSection(
                        label: 'Type',
                        help:
                            'Pick carefully: the type can’t be changed later.',
                        child: _KindPills(
                          kind: _kind,
                          onChanged: (kind) => setState(() => _kind = kind),
                        ),
                      )
                    else
                      FormSection(
                        label: 'Type',
                        help:
                            'A category’s type can’t change: its entries '
                            'would switch between spending and income.',
                        child: _LockedKind(label: kindLabel),
                      ),
                    if (expense)
                      FormSection(
                        label: 'Monthly budget (optional)',
                        help: budgetHelp(
                          isNew: saved == null,
                          thisMonth: _thisMonth,
                        ),
                        child: TextField(
                          key: const ValueKey('category-budget'),
                          controller: _budget,
                          keyboardType: TextInputType.number,
                          inputFormatters: [AmountInputFormatter()],
                          style: text.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: pillDecoration(
                            context,
                            hint: 'No budget',
                            prefix: 'Rp ',
                          ),
                        ),
                      ),
                    if (isFees) const _FeesNote(),
                    FormSection(
                      label: 'Icon',
                      child: IconChoiceGrid(
                        icons: categoryIcons,
                        selected: _iconKey,
                        onSelected: (key) => setState(() => _iconKey = key),
                      ),
                    ),
                    FormSection(
                      label: 'Colour',
                      child: ColorChoiceGrid(
                        colors: categoryColors,
                        selected: _colorValue,
                        checkColor: AppTheme.onCategorySwatch,
                        onSelected: (value) =>
                            setState(() => _colorValue = value),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: FilledButton(
                key: const ValueKey('save-category'),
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

/// Expense | Income for a new category, the picked one inverted.
class _KindPills extends StatelessWidget {
  const _KindPills({required this.kind, required this.onChanged});

  final CategoryKind kind;
  final ValueChanged<CategoryKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        for (final (k, label, icon) in [
          (CategoryKind.expense, 'Expense', Icons.north_east_rounded),
          (CategoryKind.income, 'Income', Icons.south_west_rounded),
        ])
          Expanded(
            child: ChoiceTile(
              key: ValueKey('kind-${k.name}'),
              selected: k == kind,
              onTap: () => onChanged(k),
              height: 48,
              shape: const StadiumBorder(),
              builder: (fg, bold) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  Icon(icon, size: 18, color: fg),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: fg,
                      fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A saved category's kind: shown, locked, not a choice.
class _LockedKind extends StatelessWidget {
  const _LockedKind({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('locked-kind'),
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(Icons.lock_outline, size: 18, color: scheme.onSurfaceVariant),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Why Fees has no archive button.
class _FeesNote extends StatelessWidget {
  const _FeesNote();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Icon(Icons.info_outline, size: 18, color: scheme.onSurfaceVariant),
          Expanded(
            child: Text(
              'Transfer fees are saved here, so Fees can be renamed, '
              'recoloured and budgeted, but not archived.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 13,
                height: 19 / 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the category to edit no longer exists.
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
                  'This category no longer exists.',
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
