import 'package:drift/drift.dart';
import 'package:trackwize/core/db/app_database.dart';

// Default rows inserted when the database is first created. Icons and colours
// are placeholders until the M3 mockup settles the look.

CategoriesCompanion _category(
  int sortOrder,
  String name,
  CategoryKind kind,
  String iconKey,
  int colorValue, {
  String? systemKey,
}) => CategoriesCompanion.insert(
  name: name,
  kind: kind,
  iconKey: iconKey,
  colorValue: colorValue,
  sortOrder: Value(sortOrder),
  systemKey: Value(systemKey),
);

const _e = CategoryKind.expense;
const _i = CategoryKind.income;

final List<CategoriesCompanion> defaultCategories = [
  _category(0, 'Food & Drinks', _e, 'restaurant', 0xFFE57373),
  _category(1, 'Snacks', _e, 'cookie', 0xFFFFB74D),
  _category(2, 'Groceries', _e, 'shopping_cart', 0xFF81C784),
  _category(3, 'Transport', _e, 'directions_bus', 0xFF64B5F6),
  _category(4, 'Housing', _e, 'home', 0xFF9575CD),
  _category(5, 'Bills', _e, 'receipt_long', 0xFF4DB6AC),
  _category(6, 'Entertainment', _e, 'movie', 0xFFF06292),
  _category(7, 'Family', _e, 'family_restroom', 0xFFA1887F),
  _category(8, 'Self', _e, 'spa', 0xFFBA68C8),
  _category(9, 'Utilities', _e, 'cleaning_services', 0xFF4FC3F7),
  _category(
    10,
    'Fees',
    _e,
    'account_balance',
    0xFF90A4AE,
    systemKey: CategorySystemKey.fees,
  ),
  _category(11, 'Other', _e, 'more_horiz', 0xFFBDBDBD),
  _category(0, 'Salary', _i, 'payments', 0xFF66BB6A),
  _category(1, 'Bonus', _i, 'star', 0xFFFFCA28),
  _category(2, 'Interest', _i, 'percent', 0xFF26A69A),
  _category(3, 'Gift', _i, 'redeem', 0xFFEC407A),
  _category(4, 'Other Income', _i, 'more_horiz', 0xFFBDBDBD),
];

AccountsCompanion _account(int sortOrder, String name, AccountType type) =>
    AccountsCompanion.insert(
      name: name,
      type: type,
      sortOrder: Value(sortOrder),
      iconKey: Value(type.defaultIconKey),
      colorValue: Value(type.defaultColorValue),
    );

// BCA is seeded until account management lands in M5 (the owner's call).
// A new install only; the v1 → v2 migration doesn't add it.
final List<AccountsCompanion> defaultAccounts = [
  _account(0, 'Cash', AccountType.cash),
  _account(1, 'BCA', AccountType.bank),
];
