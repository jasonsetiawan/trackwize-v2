import 'package:drift/drift.dart';
import 'package:trackwize/core/db/enums.dart';

// Flutter (drift): each class below describes one SQL table. Drift's code
// generator reads these classes and writes, into app_database.g.dart:
// - a data class per row (e.g. `Account`, immutable, like a Rust struct),
// - a "companion" per table (e.g. `AccountsCompanion`) for inserts and
//   updates, where every field is a `Value<T>` that is either set or absent,
// - the SQL `CREATE TABLE` statements.
// The getters are only a description: `integer()...()` builds a column
// definition (the trailing `()` finishes the builder). They are never called
// at runtime to read data.
//
// Column names become snake_case in SQL: `openingBalance` → opening_balance.
// Dates are stored as Unix seconds and read back as local `DateTime`s.

@DataClassName('Account')
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50).unique()();
  TextColumn get type => textEnum<AccountType>()();

  /// The balance when tracking started, in rupiah. May be negative (a debt).
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  // Added in schema v2. The defaults exist so SQLite can add these NOT NULL
  // columns to rows that already exist; the migration then sets each row
  // from its type, and new accounts get their type's values from the code
  // (see AccountType).

  /// A name the UI maps to an icon, like [Categories.iconKey].
  TextColumn get iconKey =>
      text().withDefault(const Constant('account_balance_wallet'))();

  /// ARGB colour, like `0xFF1565C0`.
  IntColumn get colorValue =>
      integer().withDefault(const Constant(0xFF8B8589))();
}

@DataClassName('Category')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50).unique()();
  TextColumn get kind => textEnum<CategoryKind>()();

  /// A name the UI maps to an icon (M3), such as `restaurant`.
  TextColumn get iconKey => text()();

  /// ARGB colour, like `0xFFE57373`.
  IntColumn get colorValue => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  /// See [CategorySystemKey]. Null for ordinary categories.
  TextColumn get systemKey => text().nullable().unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// Indexes speed up the month range queries and the per-category reports.
@DataClassName('Transaction')
@TableIndex(name: 'transactions_occurred_at', columns: {#occurredAt})
@TableIndex(name: 'transactions_category_id', columns: {#categoryId})
@TableIndex(name: 'transactions_account_id', columns: {#accountId})
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Always positive, in whole rupiah (D3). [kind] gives the direction.
  // The lint misreads drift's builder: `amount` inside check() refers to the
  // column being defined, which drift resolves at generation time.
  // ignore: recursive_getters
  IntColumn get amount => integer().check(amount.isBiggerThanValue(0))();

  /// Copied from the category when saved, so queries don't need a join.
  TextColumn get kind => textEnum<CategoryKind>()();

  // `KeyAction.restrict`: SQLite refuses to delete an account or category
  // that transactions still use. They are archived instead.
  IntColumn get accountId =>
      integer().references(Accounts, #id, onDelete: KeyAction.restrict)();
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.restrict)();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get note => text().nullable()();
  TextColumn get source => textEnum<TransactionSource>().withDefault(
    Constant(TransactionSource.manual.name),
  )();

  /// The original OCR text or notification, kept for re-parsing (D5).
  TextColumn get rawPayload => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// A monthly budget for an expense category, from [fromMonth] on (schema v3).
///
/// A budget repeats every month. Changing it adds a row starting in the
/// current month, so earlier months keep the amount they had: the budget
/// for a month is the category's latest row with `fromMonth` on or before
/// it. A row with a null [amount] clears the budget from that month on.
@DataClassName('Budget')
class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.restrict)();

  /// The first month this row applies to, as `YYYYMM` (202612 is
  /// December 2026), so months sort and compare as plain integers.
  IntColumn get fromMonth => integer()();

  /// Rupiah per month (D3), or null for "no budget from this month on".
  IntColumn get amount =>
      // ignore: recursive_getters
      integer().nullable().check(amount.isBiggerThanValue(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  // Flutter (drift): one row per category per month. Setting a budget twice
  // in the same month replaces the first (an "upsert" on this key).
  @override
  List<Set<Column>> get uniqueKeys => [
    {categoryId, fromMonth},
  ];
}

/// Money moved between two of the user's own accounts. Never income or
/// spending. A fee is stored as a linked expense transaction.
@DataClassName('Transfer')
@TableIndex(name: 'transfers_occurred_at', columns: {#occurredAt})
class Transfers extends Table {
  IntColumn get id => integer().autoIncrement()();
  // ignore: recursive_getters
  IntColumn get amount => integer().check(amount.isBiggerThanValue(0))();

  /// Mirrors the linked fee transaction's amount; 0 when there is none.
  IntColumn get fee => integer()
      // ignore: recursive_getters
      .check(fee.isBiggerOrEqualValue(0))
      .withDefault(const Constant(0))();

  // Two columns point at accounts, so each needs its own name for drift's
  // generated "account → its transfers" helpers.
  @ReferenceName('outgoingTransfers')
  IntColumn get fromAccountId =>
      integer().references(Accounts, #id, onDelete: KeyAction.restrict)();
  @ReferenceName('incomingTransfers')
  IntColumn get toAccountId =>
      integer().references(Accounts, #id, onDelete: KeyAction.restrict)();

  /// The expense created for [fee]. Restrict: that expense can only be
  /// removed by editing or deleting this transfer.
  IntColumn get feeTransactionId => integer().nullable().references(
    Transactions,
    #id,
    onDelete: KeyAction.restrict,
  )();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    'CHECK (from_account_id <> to_account_id)',
  ];
}
