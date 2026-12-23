import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/seed_data.dart';
import 'package:trackwize/core/widgets/app_icons.dart';
import 'package:trackwize/features/accounts/domain/account_style.dart';

void main() {
  test('every seeded category has its own icon', () {
    for (final category in defaultCategories) {
      final key = category.iconKey.value;
      expect(hasIcon(key), isTrue, reason: '${category.name.value}: $key');
    }
  });

  test('every account type has its own icon', () {
    for (final type in AccountType.values) {
      expect(hasIcon(type.defaultIconKey), isTrue, reason: type.name);
    }
  });

  test('the account form offers drawable icons and every type default', () {
    expect(accountIconKeys, hasLength(12));
    expect(accountIconKeys.toSet(), hasLength(12));
    for (final key in accountIconKeys) {
      expect(hasIcon(key), isTrue, reason: key);
    }
    final colours = [for (final c in accountColors) c.value];
    expect(colours, hasLength(10));
    expect(colours.toSet(), hasLength(10));
    for (final type in AccountType.values) {
      expect(accountIconKeys, contains(type.defaultIconKey), reason: type.name);
      expect(colours, contains(type.defaultColorValue), reason: type.name);
    }
  });

  test('an unknown key falls back to a neutral icon', () {
    expect(iconFor('no_such_icon'), Icons.category_outlined);
  });
}
