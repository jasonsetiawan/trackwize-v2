import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/errors/validation_exception.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(appDatabaseProvider)),
);

/// Reads and writes spending and income categories.
class CategoryRepository {
  CategoryRepository(this._db);

  final AppDatabase _db;

  /// Categories in display order, optionally only one [kind].
  Stream<List<Category>> watchAll({
    CategoryKind? kind,
    bool includeArchived = false,
  }) {
    final query = _db.select(_db.categories)
      ..orderBy([(c) => OrderingTerm(expression: c.sortOrder)]);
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

  /// Creates a category at the end of its kind's list and returns its id.
  Future<int> add({
    required String name,
    required CategoryKind kind,
    required String iconKey,
    required int colorValue,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Category name is required.');
    }
    final existing = await (_db.select(
      _db.categories,
    )..where((c) => c.name.equals(trimmed))).getSingleOrNull();
    if (existing != null) {
      throw ValidationException('A category named "$trimmed" already exists.');
    }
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

  /// Hides a category from pickers. Past transactions keep it.
  Future<void> setArchived(int id, {required bool archived}) =>
      (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(isArchived: Value(archived)),
      );
}
