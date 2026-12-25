// The choices the category form offers (M5b mockups). Plain data, so the
// form, its tests and the icon map can all check against the same lists.

/// Icons in the category form's grid (6 by 4), in display order, with the
/// names TalkBack reads out. Each key is in `app_icons.dart`, and every
/// seeded category's icon is among them.
const List<({String key, String name})> categoryIcons = [
  (key: 'restaurant', name: 'Food'),
  (key: 'coffee', name: 'Coffee'),
  (key: 'cookie', name: 'Snacks'),
  (key: 'shopping_cart', name: 'Groceries'),
  (key: 'directions_bus', name: 'Transport'),
  (key: 'local_gas_station', name: 'Fuel'),
  (key: 'home', name: 'Home'),
  (key: 'receipt_long', name: 'Bills'),
  (key: 'wifi', name: 'Internet'),
  (key: 'cleaning_services', name: 'Utilities'),
  (key: 'movie', name: 'Entertainment'),
  (key: 'flight', name: 'Travel'),
  (key: 'family_restroom', name: 'Family'),
  (key: 'spa', name: 'Self'),
  (key: 'health_and_safety', name: 'Health'),
  (key: 'school', name: 'Education'),
  (key: 'checkroom', name: 'Clothes'),
  (key: 'pets', name: 'Pets'),
  (key: 'redeem', name: 'Gift'),
  (key: 'account_balance', name: 'Fees'),
  (key: 'payments', name: 'Salary'),
  (key: 'star', name: 'Bonus'),
  (key: 'percent', name: 'Interest'),
  (key: 'more_horiz', name: 'Other'),
];

/// ARGB colours in the category form's swatches (5 by 4), in display
/// order, with the names TalkBack reads out. Every seeded category's colour
/// is among them.
///
/// Light tones, unlike the accounts' dark ones: a category is drawn as its
/// colour on a neutral tile (darkened on white cards, see
/// `AppTheme.categoryInk`) and as a slice of the donut, never under a white
/// icon.
const List<({int value, String name})> categoryColors = [
  (value: 0xFFE57373, name: 'Red'),
  (value: 0xFFF06292, name: 'Pink'),
  (value: 0xFFEC407A, name: 'Rose'),
  (value: 0xFFBA68C8, name: 'Purple'),
  (value: 0xFF9575CD, name: 'Lavender'),
  (value: 0xFF7986CB, name: 'Indigo'),
  (value: 0xFF64B5F6, name: 'Blue'),
  (value: 0xFF4FC3F7, name: 'Sky'),
  (value: 0xFF4DD0E1, name: 'Cyan'),
  (value: 0xFF4DB6AC, name: 'Teal'),
  (value: 0xFF26A69A, name: 'Jade'),
  (value: 0xFF81C784, name: 'Green'),
  (value: 0xFF66BB6A, name: 'Leaf'),
  (value: 0xFFDCE775, name: 'Lime'),
  (value: 0xFFFFCA28, name: 'Yellow'),
  (value: 0xFFFFB74D, name: 'Orange'),
  (value: 0xFFFF8A65, name: 'Coral'),
  (value: 0xFFA1887F, name: 'Brown'),
  (value: 0xFF90A4AE, name: 'Slate'),
  (value: 0xFFBDBDBD, name: 'Grey'),
];
