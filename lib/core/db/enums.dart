// Enums stored in the database. They are stored by name (text), not by index,
// so reordering or adding values never corrupts existing rows. Renaming a
// value, however, needs a migration.

enum AccountType {
  // Flutter (Dart): an "enhanced enum" can carry fields, like a Rust enum
  // with associated constants. Each value passes them to the const
  // constructor below.
  cash('account_balance_wallet', 0xFF2E7D32),
  bank('account_balance', 0xFF1565C0),
  ewallet('smartphone', 0xFF6A1B9A),

  /// A credit card. Its balance is what's owed, so it is usually negative.
  credit('credit_card', 0xFFEF6C00),

  /// Money someone owes you (a receivable). Lending is a transfer into it;
  /// being paid back is a transfer out. It can't go below Rp 0.
  receivable('handshake', 0xFF00838F);

  const AccountType(this.defaultIconKey, this.defaultColorValue);

  /// Icon a new account of this type starts with (the owner can change it).
  final String defaultIconKey;

  /// ARGB colour a new account of this type starts with.
  final int defaultColorValue;

  /// Whether the balance may go below Rp 0. Only a credit card's may: for
  /// every other type, a negative balance means an entry is missing.
  bool get mayGoNegative => this == AccountType.credit;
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
