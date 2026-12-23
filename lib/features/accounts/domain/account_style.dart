// The choices the account form offers (M5a mockups). Plain data, so the
// form, its tests and the icon map can all check against the same lists.

/// Icon keys in the account form's grid, in display order. Each one is in
/// `app_icons.dart`; every type's default icon is among them.
const List<String> accountIconKeys = [
  'account_balance_wallet', // Wallet
  'account_balance', // Bank
  'smartphone', // Phone
  'credit_card', // Card
  'payments', // Notes
  'toll', // Coins
  'savings', // Savings
  'work', // Work
  'home', // Home
  'shopping_bag', // Shopping
  'redeem', // Gift
  'star', // Star
];

/// ARGB colours in the account form's swatches, in display order, with the
/// names TalkBack reads out. Every type's default colour is among them.
const List<({int value, String name})> accountColors = [
  (value: 0xFF2E7D32, name: 'Green'),
  (value: 0xFF1565C0, name: 'Blue'),
  (value: 0xFF6A1B9A, name: 'Purple'),
  (value: 0xFFEF6C00, name: 'Orange'),
  (value: 0xFF00838F, name: 'Teal'),
  (value: 0xFFAD1457, name: 'Pink'),
  (value: 0xFF283593, name: 'Indigo'),
  (value: 0xFFF9A825, name: 'Amber'),
  (value: 0xFF4E342E, name: 'Brown'),
  (value: 0xFF455A64, name: 'Slate'),
];
