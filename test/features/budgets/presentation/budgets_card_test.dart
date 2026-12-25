import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/budgets/data/budget_repository.dart';
import 'package:trackwize/features/budgets/presentation/widgets/budgets_card.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

// The Tracker's Budgets card, live from the database. "Now" is 20 December
// 2026 (testNow): December is in progress, November is over.

void main() {
  Future<void> openTracker(
    WidgetTester tester,
    AppDatabase db, {
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 1400);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const TrackwizeApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-Tracker')));
    await tester.pumpAndSettle();
  }

  Finder inCard(Finder finder) =>
      find.descendant(of: find.byType(BudgetsCard), matching: finder);

  /// Budgets for Entertainment (Rp 100.000) and Bills (Rp 300.000) since
  /// October, and spending on both in [month].
  Future<void> seed(AppDatabase db, Month month) async {
    final fun = await categoryId(db, 'Entertainment');
    final bills = await categoryId(db, 'Bills');
    final budgets = BudgetRepository(db);
    await budgets.setBudget(fun, 100000, from: Month(2026, 10));
    await budgets.setBudget(bills, 300000, from: Month(2026, 10));
    final entries = TransactionRepository(db);
    final cash = await cashAccountId(db);
    for (final (category, amount) in [(fun, 150000), (bills, 250000)]) {
      await entries.add(
        amount: amount,
        accountId: cash,
        categoryId: category,
        occurredAt: DateTime(month.year, month.month, 10),
      );
    }
  }

  testWidgetsWithDb('no budgets: it offers to set one', (tester, db) async {
    await openTracker(tester, db);
    expect(inCard(find.text('Budgets')), findsOneWidget);
    expect(inCard(find.textContaining('No budgets yet')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('set-a-budget')));
    await tester.pumpAndSettle();
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Add expense category'), findsOneWidget);
  });

  testWidgetsWithDb('a month in progress: over is red, and a tick for '
      'today', (tester, db) async {
    await seed(db, Month(2026, 12));
    await openTracker(tester, db);

    expect(inCard(find.textContaining('Day 20 of 31')), findsOneWidget);
    // Over budget comes first.
    final rows = find.descendant(
      of: find.byType(BudgetsCard),
      matching: find.byWidgetPredicate(
        (w) => w is Semantics && (w.key as ValueKey?)?.value is String,
      ),
    );
    expect(rows, findsNWidgets(2));
    expect(
      find.bySemanticsLabel(
        'Entertainment: Rp 150.000 of Rp 100.000 · 150%, Rp 50.000 over',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Bills: Rp 250.000 of Rp 300.000 · 83%, Rp 50.000 left',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('All budgets: Rp 400.000 of Rp 400.000, Rp 0 left'),
      findsOneWidget,
    );
    final overText = tester.widget<Text>(inCard(find.text('Rp 50.000 over')));
    expect(overText.style?.color, const Color(0xFFF28B82));
    // One tick on each category's bar and on the total.
    expect(inCard(find.byKey(const ValueKey('budget-tick'))), findsNWidgets(3));
    expect(
      tester.getTopLeft(find.byType(BudgetsCard)).dy,
      lessThan(tester.getTopLeft(find.text('Spending by category')).dy),
    );
  });

  testWidgetsWithDb('a finished month: no tick, and it says so', (
    tester,
    db,
  ) async {
    await seed(db, Month(2026, 11));
    await openTracker(tester, db);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();

    expect(inCard(find.text('All of November.')), findsOneWidget);
    expect(inCard(find.byKey(const ValueKey('budget-tick'))), findsNothing);
    expect(inCard(find.text('Rp 50.000 over')), findsOneWidget);
  });

  testWidgetsWithDb('light mode: over is the darker red', (tester, db) async {
    await seed(db, Month(2026, 12));
    await openTracker(tester, db, brightness: Brightness.light);
    final overText = tester.widget<Text>(inCard(find.text('Rp 50.000 over')));
    expect(overText.style?.color, const Color(0xFFB3261E));
  });

  testWidgetsWithDb('Edit opens Settings › Categories', (tester, db) async {
    await openTracker(tester, db);
    await tester.tap(find.byKey(const ValueKey('edit-budgets')));
    await tester.pumpAndSettle();
    expect(find.text('Add expense category'), findsOneWidget);
  });
}
