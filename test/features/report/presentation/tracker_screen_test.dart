import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/report/presentation/tracker_screen.dart';
import 'package:trackwize/features/report/presentation/widgets/category_breakdown.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

// The Tracker tab, live from the database. "Now" is Sunday 20 December 2026
// (testNow), so December is the month in progress and November is finished.

void main() {
  Future<void> openTracker(
    WidgetTester tester,
    AppDatabase db, {
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 900);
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

  Future<void> previousMonth(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
  }

  // The other tabs stay alive offstage, with scroll views of their own.
  Finder trackerScroll() => find
      .descendant(
        of: find.byType(TrackerScreen),
        matching: find.byType(Scrollable),
      )
      .first;

  /// [text] inside the "Spending by category" card (Snacks, say, is also
  /// a row of the comparison further down).
  Finder inCategories(String text) => find.descendant(
    of: find.byType(CategoryBreakdown),
    matching: find.text(text),
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: trackerScroll());
    await tester.pumpAndSettle();
  }

  late TransactionRepository transactions;
  late int cash;

  Future<void> add(
    AppDatabase db,
    String category,
    int amount,
    DateTime at,
  ) async {
    await transactions.add(
      amount: amount,
      accountId: cash,
      categoryId: await categoryId(db, category),
      occurredAt: at,
    );
  }

  /// The mockup's November (4.850.000 over 7 categories) and October.
  Future<void> seedNovember(AppDatabase db) async {
    transactions = TransactionRepository(db);
    cash = await cashAccountId(db);
    await add(db, 'Salary', 8650000, DateTime(2026, 11, 1, 8));
    await add(db, 'Housing', 1750000, DateTime(2026, 11, 1, 9));
    await add(db, 'Food & Drinks', 1240000, DateTime(2026, 11, 14, 12));
    await add(db, 'Groceries', 620000, DateTime(2026, 11, 7, 10));
    await add(db, 'Transport', 480000, DateTime(2026, 11, 20, 8));
    await add(db, 'Bills', 410000, DateTime(2026, 11, 10, 9));
    await add(db, 'Entertainment', 230000, DateTime(2026, 11, 21, 19));
    await add(db, 'Snacks', 120000, DateTime(2026, 11, 28, 15));
    // October: 4.330.000.
    await add(db, 'Housing', 1750000, DateTime(2026, 10, 1));
    await add(db, 'Food & Drinks', 980000, DateTime(2026, 10, 12));
    await add(db, 'Groceries', 700000, DateTime(2026, 10, 9));
    await add(db, 'Transport', 310000, DateTime(2026, 10, 15));
    await add(db, 'Bills', 395000, DateTime(2026, 10, 10));
    await add(db, 'Snacks', 145000, DateTime(2026, 10, 20));
    await add(db, 'Family', 50000, DateTime(2026, 10, 24));
  }

  testWidgetsWithDb('a month with no spending shows the empty card', (
    tester,
    db,
  ) async {
    await openTracker(tester, db);

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Nothing to report yet'), findsOneWidget);
    expect(find.byType(PieChart), findsNothing);
    expect(find.byType(BarChart), findsNothing);
  });

  testWidgetsWithDb('a finished month: donut, top 5 and "2 more"', (
    tester,
    db,
  ) async {
    await seedNovember(db);
    await openTracker(tester, db);
    await previousMonth(tester);

    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Spending by category'), findsOneWidget);
    expect(find.text('in November'), findsOneWidget);
    // The donut: the top 5 and one grey slice for the rest.
    final pie = tester.widget<PieChart>(find.byType(PieChart));
    expect(pie.data.sections.map((s) => s.value), [
      1750000,
      1240000,
      620000,
      480000,
      410000,
      350000,
    ]);
    expect(
      find.bySemanticsLabel(
        'Spent Rp 4.850.000 in November. By category: Housing 36%, '
        'Food & Drinks 26%, Groceries 13%, Transport 10%, Bills 8%, 2 more',
      ),
      findsOneWidget,
    );
    // The list: the same top 5, then the rest folded into one row.
    for (final percent in ['36%', '26%', '13%', '10%', '8%', '7%']) {
      expect(find.text(percent), findsOneWidget);
    }
    expect(find.text('2 more categories'), findsOneWidget);
    expect(find.text('Rp 350.000'), findsOneWidget);
    expect(inCategories('Snacks'), findsNothing);

    // Clear of the floating tab bar, which would take the tap.
    // (A drag would fling the page much further; a jump is exact.)
    final position = tester.state<ScrollableState>(trackerScroll()).position;
    position.jumpTo(position.pixels + 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 more categories'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Show fewer'));
    expect(find.text('Show fewer'), findsOneWidget);
    expect(inCategories('Snacks'), findsOneWidget);
    expect(find.text('5%'), findsOneWidget);
    expect(find.text('2%'), findsOneWidget);

    await tester.tap(find.text('Show fewer'));
    await tester.pumpAndSettle();
    expect(inCategories('Snacks'), findsNothing);
  });

  testWidgetsWithDb('day by day: true to scale, tap a bar for its total', (
    tester,
    db,
  ) async {
    await seedNovember(db);
    await openTracker(tester, db);
    await previousMonth(tester);
    await scrollTo(tester, find.byType(BarChart));

    expect(
      find.text('Average Rp 161.667 a day (dashed). Tap a bar.'),
      findsOneWidget,
    );
    final chart = tester.widget<BarChart>(find.byType(BarChart));
    final rods = [for (final g in chart.data.barGroups) g.barRods.single];
    expect(rods, hasLength(30));
    // Rent day is the tallest, drawn to its real height.
    expect(chart.data.maxY, 1750000);
    expect(rods.first.toY, 1750000);
    expect(chart.data.extraLinesData.horizontalLines.single.y, 161667);
    // November is over: no day is still to come.
    expect(rods.where((r) => r.borderDashArray != null), isEmpty);

    // Tap the 1st (the left-most bar), near the top of its column.
    final rect = tester.getRect(find.byType(BarChart));
    final barWidth = (rect.width - 3 * 29) / 30;
    await tester.tapAt(Offset(rect.left + barWidth / 2, rect.top + 4));
    await tester.pumpAndSettle();
    expect(find.text('Sun, 1 Nov: Rp 1.750.000 spent'), findsOneWidget);
    // The other bars dim.
    final picked = tester.widget<BarChart>(find.byType(BarChart));
    final colours = [
      for (final g in picked.data.barGroups) g.barRods.single.color!.a,
    ];
    expect(colours.first, 1);
    expect(colours[6], lessThan(1)); // the 7th: groceries

    // Tapping it again goes back to the average.
    await tester.tapAt(Offset(rect.left + barWidth / 2, rect.top + 4));
    await tester.pumpAndSettle();
    expect(find.textContaining('Average'), findsOneWidget);
  });

  testWidgetsWithDb('compared with October: headline, up, down, Show all', (
    tester,
    db,
  ) async {
    await seedNovember(db);
    await openTracker(tester, db);
    await previousMonth(tester);
    await scrollTo(tester, find.text('Compared with October'));

    expect(find.text('Spent 12% more than October'), findsOneWidget);
    expect(find.text('Rp 4.850.000 vs Rp 4.330.000'), findsOneWidget);
    expect(find.text('Went up'), findsOneWidget);
    expect(find.text('+Rp 260.000'), findsOneWidget); // Food & Drinks
    expect(find.text('New, nothing last month'), findsOneWidget); // Fun
    expect(find.text('+Rp 170.000'), findsOneWidget); // Transport
    expect(find.text('Went down'), findsOneWidget);
    expect(find.text('-Rp 80.000'), findsOneWidget); // Groceries
    expect(find.text('None this month, Rp 50.000 before'), findsOneWidget);
    expect(find.text('-Rp 25.000'), findsOneWidget); // Snacks
    // Bills (+15.000) and Housing (no change) wait for Show all.
    expect(find.text('+Rp 15.000'), findsNothing);

    await scrollTo(tester, find.text('Show all 8 categories'));
    await tester.tap(find.text('Show all 8 categories'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('No change'));
    expect(find.text('Everything else'), findsOneWidget);
    expect(find.text('+Rp 15.000'), findsOneWidget);
    expect(find.text('No change'), findsOneWidget);
    expect(find.text('Show less'), findsOneWidget);
  });

  testWidgetsWithDb('the month in progress: the same days of last month', (
    tester,
    db,
  ) async {
    transactions = TransactionRepository(db);
    cash = await cashAccountId(db);
    // 1–20 November: 400.000. Later in November: not compared.
    await add(db, 'Food & Drinks', 400000, DateTime(2026, 11, 5));
    await add(db, 'Food & Drinks', 900000, DateTime(2026, 11, 25));
    // December so far: 300.000. A bill dated the 28th isn't spent yet.
    await add(db, 'Food & Drinks', 300000, DateTime(2026, 12, 3));
    await add(db, 'Bills', 250000, DateTime(2026, 12, 28));
    await openTracker(tester, db);

    expect(find.text('so far'), findsOneWidget);
    await scrollTo(tester, find.byType(BarChart));
    // 300.000 over the 20 days so far.
    expect(
      find.text('Average Rp 15.000 a day (dashed). Tap a bar.'),
      findsOneWidget,
    );
    expect(find.text('Today'), findsNothing); // the 20th has no tick
    final chart = tester.widget<BarChart>(find.byType(BarChart));
    final future = [
      for (final (i, g) in chart.data.barGroups.indexed)
        if (g.barRods.single.borderDashArray != null) i + 1,
    ];
    expect(future, [for (var d = 21; d <= 31; d++) d]);

    await scrollTo(tester, find.text('Compared with November'));
    expect(find.text('Spent 25% less than 1–20 Nov'), findsOneWidget);
    expect(
      find.text('Rp 300.000 vs Rp 400.000, the same 20 days'),
      findsOneWidget,
    );
  });

  testWidgetsWithDb('the month is shared with Transactions', (
    tester,
    db,
  ) async {
    await openTracker(tester, db);
    await previousMonth(tester);
    expect(find.text('November 2026'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tab-Transactions')));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
  });

  testWidgetsWithDb('light mode draws every section', (tester, db) async {
    await seedNovember(db);
    await openTracker(tester, db, brightness: Brightness.light);
    await previousMonth(tester);

    expect(
      Theme.of(tester.element(find.byType(PieChart))).brightness,
      Brightness.light,
    );
    await scrollTo(tester, find.text('Show all 8 categories'));
    expect(tester.takeException(), isNull);
  });
}
