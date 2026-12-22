import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/features/accounts/presentation/portfolio_screen.dart';
import 'package:trackwize/features/report/presentation/tracker_screen.dart';
import 'package:trackwize/features/transactions/presentation/entry_form_screen.dart';
import 'package:trackwize/features/transactions/presentation/transactions_screen.dart';

import '../../../helpers/test_app.dart';

void main() {
  // Flutter: semantics is the tree TalkBack reads. Tests find the tabs and
  // the + button by their spoken labels, which also checks those labels
  // exist.
  /// A widget test that starts the app with semantics switched on. The
  /// handle must be disposed inside the test body: Flutter checks for
  /// leftover handles before any tearDown runs.
  void testApp(String description, Future<void> Function(WidgetTester) body) {
    testWidgetsWithDb(description, (tester, db) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides(db),
          child: const TrackwizeApp(),
        ),
      );
      await tester.pumpAndSettle();
      await body(tester);
      semantics.dispose();
    });
  }

  Finder tab(String label) => find.byKey(ValueKey('tab-$label'));
  Finder addButton() => find.bySemanticsLabel('Add entry');

  testApp('starts on Transactions, with the + button', (tester) async {
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(addButton(), findsOneWidget);
    expect(
      tester.getSemantics(tab('Transactions')),
      matchesSemantics(
        label: 'Transactions',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
  });

  testApp('TalkBack can switch tabs', (tester) async {
    // Flutter (testing): this sends the "tap" a screen reader sends on a
    // double-tap, straight to the tab's semantics node.
    tester.semantics.tap(find.semantics.byLabel('Portfolio'));
    await tester.pumpAndSettle();
    expect(find.byType(PortfolioScreen), findsOneWidget);
  });

  testApp('switches tabs; + only shows on Transactions', (tester) async {
    await tester.tap(tab('Portfolio'));
    await tester.pumpAndSettle();
    expect(find.byType(PortfolioScreen), findsOneWidget);
    expect(addButton(), findsNothing);

    await tester.tap(tab('Tracker'));
    await tester.pumpAndSettle();
    expect(find.byType(TrackerScreen), findsOneWidget);
    expect(addButton(), findsNothing);

    await tester.tap(tab('Transactions'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(addButton(), findsOneWidget);
  });

  testApp('+ opens the form over the tabs; × closes it', (tester) async {
    await tester.tap(addButton());
    await tester.pumpAndSettle();
    expect(find.byType(EntryFormScreen), findsOneWidget);
    // The bottom bar is underneath the full-screen form, so not tappable.
    expect(tab('Portfolio').hitTestable(), findsNothing);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(EntryFormScreen), findsNothing);
    expect(find.byType(TransactionsScreen), findsOneWidget);
  });
}
