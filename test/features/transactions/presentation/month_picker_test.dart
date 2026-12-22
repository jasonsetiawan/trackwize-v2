import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

// Tapping the month title opens a sheet to jump to any month.

void main() {
  Future<void> startApp(WidgetTester tester, AppDatabase db) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const TrackwizeApp()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder title() => find.bySemanticsLabel(RegExp(r'^Pick a month, now '));
  Finder tile(String label) => find.bySemanticsLabel(label);

  testWidgetsWithDb('jump a year back, then return to this month', (
    tester,
    db,
  ) async {
    // Something to see a year ago.
    await TransactionRepository(db).add(
      amount: 30000,
      accountId: await cashAccountId(db),
      categoryId: await categoryId(db, 'Food & Drinks'),
      occurredAt: DateTime(2025, 12, 5, 12),
      note: 'Last year lunch',
    );
    await startApp(tester, db);
    expect(find.text('December 2026'), findsOneWidget);
    // TalkBack can open it too.
    expect(
      tester.getSemantics(title()),
      isSemantics(isButton: true, hasTapAction: true),
    );

    await tap(tester, title());
    expect(find.text('2026'), findsOneWidget);
    // This month is both on screen and today's month.
    expect(tile('December 2026, this month'), findsOneWidget);
    expect(
      tester.getSemantics(tile('December 2026, this month')),
      matchesSemantics(
        label: 'December 2026, this month',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );

    await tap(tester, find.byTooltip('Previous year'));
    expect(find.text('2025'), findsOneWidget);
    await tap(tester, tile('December 2025'));

    // The sheet closes and the list shows that month.
    expect(find.text('2025'), findsNothing);
    expect(find.text('December 2025'), findsOneWidget);
    expect(find.text('Last year lunch'), findsOneWidget);

    // The sheet opens on the year on screen; This month jumps back.
    await tap(tester, title());
    expect(find.text('2025'), findsOneWidget);
    await tap(tester, find.text('This month'));
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Last year lunch'), findsNothing);
  });

  testWidgetsWithDb('dismissing the sheet keeps the month', (tester, db) async {
    await startApp(tester, db);
    await tap(tester, title());
    // Tap above the sheet, on the dimmed screen.
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    expect(find.text('This month'), findsNothing);
    expect(find.text('December 2026'), findsOneWidget);
  });

  testWidgetsWithDb('the years stop where the entry form stops', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await tap(tester, title());
    // Next year is the last one, as entries can be dated up to then.
    await tap(tester, find.byTooltip('Next year'));
    expect(find.text('2027'), findsOneWidget);
    final next = tester.widget<IconButton>(
      find
          .ancestor(
            of: find.byIcon(Icons.chevron_right_rounded),
            matching: find.byType(IconButton),
          )
          .last,
    );
    expect(next.onPressed, isNull);
  });
}
