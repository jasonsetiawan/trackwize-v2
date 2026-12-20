import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/features/transactions/presentation/transactions_screen.dart';

void main() {
  // A widget test builds widgets in a fake environment (no device needed) and
  // inspects the resulting tree.
  testWidgets('app starts on the Transactions tab', (tester) async {
    // pumpWidget builds the tree and renders one frame. ProviderScope is
    // needed, as in main.dart, because widgets read providers.
    await tester.pumpWidget(const ProviderScope(child: TrackwizeApp()));
    // Flutter: `pumpAndSettle` keeps rendering frames until animations and
    // route transitions have finished.
    await tester.pumpAndSettle();

    expect(find.byType(TransactionsScreen), findsOneWidget);
  });

  testWidgets('follows the phone: light by day, dark when the phone is dark', (
    tester,
  ) async {
    // Flutter: `tester.platformDispatcher` fakes what the phone reports,
    // here its light/dark setting.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const ProviderScope(child: TrackwizeApp()));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(TransactionsScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
