import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/seed_data.dart';
import 'package:trackwize/core/widgets/app_icons.dart';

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

  test('an unknown key falls back to a neutral icon', () {
    expect(iconFor('no_such_icon'), Icons.category_outlined);
  });
}
