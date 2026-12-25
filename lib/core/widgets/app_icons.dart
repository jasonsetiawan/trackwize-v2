import 'package:flutter/material.dart';

// The database stores an icon as a short text key (`iconKey`), so rows stay
// readable and don't depend on Flutter's internal icon numbers. This maps a
// key to the icon drawn on screen.
//
// Flutter: Icons.* are `const` values. Flutter strips unused icons from the
// release build, which only works when each icon is named in the code like
// this rather than looked up by number at runtime.
const Map<String, IconData> _icons = {
  // Categories.
  'restaurant': Icons.restaurant_rounded,
  'cookie': Icons.cookie_outlined,
  'shopping_cart': Icons.shopping_cart_outlined,
  'directions_bus': Icons.directions_bus_outlined,
  'home': Icons.home_outlined,
  'receipt_long': Icons.receipt_long_outlined,
  'movie': Icons.movie_outlined,
  'family_restroom': Icons.family_restroom_rounded,
  'spa': Icons.spa_outlined,
  'cleaning_services': Icons.cleaning_services_outlined,
  'account_balance': Icons.account_balance_outlined,
  'more_horiz': Icons.more_horiz_rounded,
  'payments': Icons.payments_outlined,
  'star': Icons.star_outline_rounded,
  'percent': Icons.percent_rounded,
  'redeem': Icons.redeem_rounded,
  // More for the category form (M5b).
  'coffee': Icons.coffee_outlined,
  'local_gas_station': Icons.local_gas_station_outlined,
  'wifi': Icons.wifi_rounded,
  'flight': Icons.flight_rounded,
  'health_and_safety': Icons.health_and_safety_outlined,
  'school': Icons.school_outlined,
  'checkroom': Icons.checkroom_rounded,
  'pets': Icons.pets_rounded,
  // Accounts.
  'account_balance_wallet': Icons.account_balance_wallet_outlined,
  'smartphone': Icons.smartphone_rounded,
  'credit_card': Icons.credit_card_rounded,
  'toll': Icons.toll_outlined,
  'savings': Icons.savings_outlined,
  'work': Icons.work_outline_rounded,
  'shopping_bag': Icons.shopping_bag_outlined,
  'handshake': Icons.handshake_outlined,
};

/// The icon for a stored [key], or a neutral one if the key is unknown.
IconData iconFor(String key) => _icons[key] ?? Icons.category_outlined;

/// Whether [key] has its own icon (used by tests to check the seed data).
bool hasIcon(String key) => _icons.containsKey(key);
