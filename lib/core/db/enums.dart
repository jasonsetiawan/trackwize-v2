// Enums stored in the database. They are stored by name (text), not by index,
// so reordering or adding values never corrupts existing rows. Renaming a
// value, however, needs a migration.

enum AccountType {
  // Flutter (Dart): an "enhanced enum" can carry fields, like a Rust enum
  // with associated constants. Each value passes them to the const
  // constructor below.
  cash('account_balance_wallet', 0xFF2E7D32),
  bank('account_balance', 0xFF1565C0),
  ewallet('smartphone', 0xFF6A1B9A);

  const AccountType(this.defaultIconKey, this.defaultColorValue);

  /// Icon a new account of this type starts with (user-changeable in M5).
  final String defaultIconKey;

  /// ARGB colour a new account of this type starts with.
  final int defaultColorValue;
}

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
