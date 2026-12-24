import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/settings/app_preferences.dart';

import '../../../helpers/test_app.dart';

void main() {
  Future<void> openSettings(
    WidgetTester tester,
    AppDatabase db,
    AppPreferences prefs, {
    Brightness phone = Brightness.light,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 1400);
    tester.platformDispatcher.platformBrightnessTestValue = phone;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db, prefs: prefs),
        child: const TrackwizeApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-Portfolio')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  ThemeMode appTheme(WidgetTester tester) =>
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

  Brightness screen(WidgetTester tester) =>
      Theme.of(tester.element(find.text('Dark mode'))).brightness;

  Finder darkSwitch() => find.byKey(const ValueKey('dark-mode'));

  testWidgetsWithDb('a fresh install follows the phone until switched', (
    tester,
    db,
  ) async {
    final values = <String, String>{};
    await openSettings(
      tester,
      db,
      AppPreferences.memory(values),
      phone: Brightness.dark,
    );
    expect(find.text('Appearance'), findsOneWidget);
    expect(appTheme(tester), ThemeMode.system);
    // The phone is dark, so the switch shows on.
    expect(screen(tester), Brightness.dark);
    expect(
      tester.getSemantics(darkSwitch()),
      matchesSemantics(
        label: 'Dark mode',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );

    await tester.tap(darkSwitch());
    await tester.pumpAndSettle();
    expect(appTheme(tester), ThemeMode.light);
    expect(screen(tester), Brightness.light);
    expect(values, {'theme_mode': 'light'});
  });

  testWidgetsWithDb('tapping the row switches too, and the choice stays', (
    tester,
    db,
  ) async {
    final values = <String, String>{};
    await openSettings(tester, db, AppPreferences.memory(values));
    expect(screen(tester), Brightness.light);

    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(screen(tester), Brightness.dark);
    expect(values, {'theme_mode': 'dark'});
    // Fixed now: the phone turning light doesn't change it.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(screen(tester), Brightness.dark);
  });

  testWidgetsWithDb('a saved theme applies from the start', (tester, db) async {
    await openSettings(
      tester,
      db,
      AppPreferences.memory({'theme_mode': 'dark'}),
    );
    expect(appTheme(tester), ThemeMode.dark);
    expect(screen(tester), Brightness.dark);
  });
}
