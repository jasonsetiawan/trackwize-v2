// The choices the account form offers (M5a mockups). Plain data, so the
// form, its tests and the icon map can all check against the same lists.

/// Icons in the account form's grid, in display order, with the names
/// TalkBack reads out. Each key is in `app_icons.dart`; every type's default
/// icon is among them.
const List<({String key, String name})> accountIcons = [
  (key: 'account_balance_wallet', name: 'Wallet'),
  (key: 'account_balance', name: 'Bank'),
  (key: 'smartphone', name: 'Phone'),
  (key: 'credit_card', name: 'Card'),
  (key: 'payments', name: 'Notes'),
  (key: 'toll', name: 'Coins'),
  (key: 'savings', name: 'Savings'),
  (key: 'work', name: 'Work'),
  (key: 'home', name: 'Home'),
  (key: 'shopping_bag', name: 'Shopping'),
  (key: 'redeem', name: 'Gift'),
  // Replaced Star when the Receivable type came (its default icon).
  (key: 'handshake', name: 'Handshake'),
];

/// The keys of [accountIcons], in the same order.
final List<String> accountIconKeys = [for (final i in accountIcons) i.key];

/// ARGB colours in the account form's swatches, in display order, with the
/// names TalkBack reads out. Every type's default colour is among them.
///
/// A curated set rather than a free picker: each one keeps the badge's
/// white icon readable (contrast of at least 3:1, checked by a test), so
/// no pale colour can hide it. Colours are stored as full ARGB values, so
/// a free picker could still come later without a migration.
const List<({int value, String name})> accountColors = [
  (value: 0xFF2E7D32, name: 'Green'),
  (value: 0xFF1565C0, name: 'Blue'),
  (value: 0xFF6A1B9A, name: 'Purple'),
  (value: 0xFFEF6C00, name: 'Orange'),
  (value: 0xFF00838F, name: 'Teal'),
  (value: 0xFFAD1457, name: 'Pink'),
  (value: 0xFF283593, name: 'Indigo'),
  // Replaced Amber (0xFFF9A825), which hid the white icon.
  (value: 0xFFB07A00, name: 'Gold'),
  (value: 0xFF4E342E, name: 'Brown'),
  (value: 0xFF455A64, name: 'Slate'),
  (value: 0xFFC62828, name: 'Red'),
  (value: 0xFFD84315, name: 'Rust'),
  (value: 0xFF558B2F, name: 'Olive'),
  (value: 0xFF0277BD, name: 'Sky'),
  (value: 0xFF4527A0, name: 'Violet'),
  (value: 0xFFC2185B, name: 'Raspberry'),
  (value: 0xFF1B5E20, name: 'Forest'),
  (value: 0xFF0D47A1, name: 'Navy'),
  (value: 0xFF00695C, name: 'Pine'),
  (value: 0xFF424242, name: 'Graphite'),
];
