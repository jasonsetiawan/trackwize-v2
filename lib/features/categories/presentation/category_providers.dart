import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/categories/data/category_repository.dart';

// Flutter (Riverpod): `.family` makes one provider per argument, like a
// memoised function: `categoriesProvider(CategoryKind.expense)` and
// `categoriesProvider(CategoryKind.income)` are two separate, cached
// streams.

/// Categories you can pick for [CategoryKind]: not archived, in display
/// order (the form's grid).
final categoriesProvider = StreamProvider.family<List<Category>, CategoryKind>(
  (ref, kind) => ref.watch(categoryRepositoryProvider).watchAll(kind: kind),
);

/// Every category, archived included, so old entries can still show the
/// category they used.
final allCategoriesProvider = StreamProvider<List<Category>>(
  (ref) =>
      ref.watch(categoryRepositoryProvider).watchAll(includeArchived: true),
);
