import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/features/transactions/presentation/transactions_screen.dart';

import 'helpers/test_app.dart';

void main() {
  // A widget test builds widgets in a fake environment (no device needed) and
  // inspects the resulting tree.
  testWidgetsWithDb('app starts on the Transactions tab', (tester, db) async {
    // pumpWidget builds the tree and renders one frame. ProviderScope is
    // needed, as in main.dart, because widgets read providers; here it
    // reads an in-memory database (`db`) instead of the file on the phone.
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const TrackwizeApp()),
    );
    // Flutter: `pumpAndSettle` keeps rendering frames until animations and
    // route transitions have finished.
    await tester.pumpAndSettle();

    expect(find.byType(TransactionsScreen), findsOneWidget);
  });

  testWidgetsWithDb('follows the phone: light by day, dark when it is dark', (
    tester,
    db,
  ) async {
    // Flutter: `tester.platformDispatcher` fakes what the phone reports,
    // here its light/dark setting.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const TrackwizeApp()),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(TransactionsScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
