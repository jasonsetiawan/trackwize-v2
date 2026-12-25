import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/errors/validation_exception.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/budgets/data/budget_repository.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(
    ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Reads and writes spending and income categories. Categories are
/// archived, never deleted: their entries and past reports keep them.
class CategoryRepository {
  CategoryRepository(this._db, {DateTime Function() clock = DateTime.now})
    : _clock = clock;

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// Categories in display order, optionally only one [kind].
  Stream<List<Category>> watchAll({
    CategoryKind? kind,
    bool includeArchived = false,
  }) {
    final query = _db.select(_db.categories)
      ..orderBy([
        (c) => OrderingTerm(expression: c.sortOrder),
        (c) => OrderingTerm(expression: c.id),
      ]);
    if (kind != null) {
      // `equalsValue` compares through the enum ↔ text converter.
      query.where((c) => c.kind.equalsValue(kind));
    }
    if (!includeArchived) {
      query.where((c) => c.isArchived.equals(false));
    }
    return query.watch();
  }

  Future<Category?> getById(int id) => (_db.select(
    _db.categories,
  )..where((c) => c.id.equals(id))).getSingleOrNull();

  /// A category the app relies on, such as [CategorySystemKey.fees].
  Future<Category> getBySystemKey(String key) => (_db.select(
    _db.categories,
  )..where((c) => c.systemKey.equals(key))).getSingle();

  /// How many transactions use category [id] (for the archive message).
  Future<int> countEntries(int id) async {
    final count = _db.transactions.id.count();
    final row =
        await (_db.selectOnly(_db.transactions)
              ..addColumns([count])
              ..where(_db.transactions.categoryId.equals(id)))
            .getSingle();
    return row.read(count) ?? 0;
  }

  /// Creates a category at the end of its kind's list and returns its id.
  Future<int> add({
    required String name,
    required CategoryKind kind,
    required String iconKey,
    required int colorValue,
  }) async {
    final trimmed = await _checkName(name);
    final maxOrder = _db.categories.sortOrder.max();
    final row =
        await (_db.selectOnly(_db.categories)
              ..addColumns([maxOrder])
              ..where(_db.categories.kind.equalsValue(kind)))
            .getSingle();
    return _db
        .into(_db.categories)
        .insert(
          CategoriesCompanion.insert(
            name: trimmed,
            kind: kind,
            iconKey: iconKey,
            colorValue: colorValue,
            sortOrder: Value((row.read(maxOrder) ?? -1) + 1),
          ),
        );
  }

  /// Renames or restyles category [id]. Its kind never changes: every entry
  /// copied it when saved, so switching would quietly turn spending into
  /// income.
  Future<void> update(
    int id, {
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final trimmed = await _checkName(name, exceptId: id);
    final changed =
        await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
          CategoriesCompanion(
            name: Value(trimmed),
            iconKey: Value(iconKey),
            colorValue: Value(colorValue),
          ),
        );
    if (changed == 0) {
      throw ValidationException('Category $id no longer exists.');
    }
  }

  /// Saves a new order for one kind's list: [ids] from first to last.
  /// Categories not in [ids] (such as archived ones) keep their place.
  Future<void> reorder(List<int> ids) => _db.transaction(() async {
    for (final (index, id) in ids.indexed) {
      await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(sortOrder: Value(index)),
      );
    }
  });

  /// Archives or restores a category. An archived one leaves the pickers;
  /// its entries keep it and past reports still show it.
  ///
  /// Archiving also ends its budget from this month on (earlier months
  /// keep theirs). Restoring doesn't bring the budget back. A category the
  /// app relies on (Fees) can't be archived.
  Future<void> setArchived(int id, {required bool archived}) =>
      _db.transaction(() async {
        final category = await getById(id);
        if (category == null) {
          throw ValidationException('Category $id no longer exists.');
        }
        if (archived && category.systemKey != null) {
          throw ValidationException(
            '${category.name} holds transfer fees, so it can’t be archived.',
          );
        }
        await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
          CategoriesCompanion(isArchived: Value(archived)),
        );
        final month = Month.of(_clock());
        if (archived &&
            await BudgetRepository(_db).amountFor(id, month) != null) {
          // Flutter (drift): `insertOnConflictUpdate` would match on the
          // primary key; here the clash is on (category, month), so name it.
          await _db
              .into(_db.budgets)
              .insert(
                BudgetsCompanion.insert(categoryId: id, fromMonth: month.key),
                onConflict: DoUpdate(
                  (_) => const BudgetsCompanion(amount: Value(null)),
                  target: [_db.budgets.categoryId, _db.budgets.fromMonth],
                ),
              );
        }
      });

  /// The trimmed [name], if it's not blank and no other category has it.
  /// Names are unique across expense and income alike.
  Future<String> _checkName(String name, {int? exceptId}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Category name is required.');
    }
    final existing = await (_db.select(
      _db.categories,
    )..where((c) => c.name.equals(trimmed))).getSingleOrNull();
    if (existing != null && existing.id != exceptId) {
      throw ValidationException('A category named "$trimmed" already exists.');
    }
    return trimmed;
  }
}
