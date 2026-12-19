// Enums stored in the database. They are stored by name (text), not by index,
// so reordering or adding values never corrupts existing rows. Renaming a
// value, however, needs a migration.

enum AccountType { cash, bank, ewallet }

/// Whether money comes in or goes out. Used by categories and transactions.
enum CategoryKind { expense, income }

/// Where a transaction came from (D5).
enum TransactionSource { manual, ocr, notification }

/// Stable keys for categories the app itself relies on. The user may rename
/// such a category, so code finds it by key, never by name.
abstract final class CategorySystemKey {
  /// Receives the fee expense that a transfer with a fee creates.
  static const fees = 'fees';
}
