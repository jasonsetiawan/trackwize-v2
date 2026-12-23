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
    expect(colours, hasLength(20));
    expect(colours.toSet(), hasLength(20));
    expect({for (final c in accountColors) c.name}, hasLength(20));
    for (final type in AccountType.values) {
      expect(accountIconKeys, contains(type.defaultIconKey), reason: type.name);
      expect(colours, contains(type.defaultColorValue), reason: type.name);
    }
  });

  test('every account colour keeps the white badge icon readable', () {
    // WCAG's contrast ratio for icons and other non-text parts is 3:1.
    const white = 1.0; // The luminance of white.
    for (final c in accountColors) {
      final l = Color(c.value).computeLuminance();
      final ratio = (white + 0.05) / (l + 0.05);
      expect(ratio, greaterThanOrEqualTo(3), reason: c.name);
    }
  });

  test('an unknown key falls back to a neutral icon', () {
    expect(iconFor('no_such_icon'), Icons.category_outlined);
  });
}
