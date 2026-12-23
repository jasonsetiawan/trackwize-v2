import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/accounts/presentation/account_form_screen.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

// Settings › Accounts and the account form, driven through the whole app:
// Portfolio's gear, Settings, the list, the form. The seeded Cash and BCA
// hold Rp 10.000.000 each (see openTestDatabase).

void main() {
  Future<void> startApp(WidgetTester tester, AppDatabase db) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const TrackwizeApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-Portfolio')));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder key(String k) => find.byKey(ValueKey(k));

  /// Portfolio › gear › Accounts.
  Future<void> openAccounts(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Settings'));
    await tap(tester, key('settings-accounts'));
  }

  /// [finder], but only inside the form or list, not in a pop-up message.
  Finder inPage(Finder finder) =>
      find.descendant(of: find.byType(Scrollable).first, matching: finder);

  Future<List<String>> names(AppDatabase db) async => [
    for (final a in await AccountRepository(db).getAll()) a.name,
  ];

  testWidgetsWithDb('the gear opens Settings, and Settings the accounts', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await tap(tester, find.byTooltip('Settings'));
    expect(find.text('Manage'), findsOneWidget);
    expect(find.text('2 active'), findsOneWidget);
    expect(find.text('2.0.0-dev'), findsOneWidget);

    await tap(tester, key('settings-accounts'));
    expect(find.textContaining('Drag ≡ to change the order'), findsOneWidget);
    // Cash's name and type, then BCA's type.
    expect(find.text('Cash'), findsNWidgets(2));
    expect(find.text('Bank'), findsOneWidget);
    expect(find.text('Rp 10.000.000'), findsNWidgets(2));
    expect(find.text('Add account'), findsOneWidget);
    // Nothing archived yet, so no Archived section.
    expect(key('archived-toggle'), findsNothing);

    // Back to Settings, then to Portfolio.
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Total balance'), findsOneWidget);
  });

  testWidgetsWithDb('adds a credit card, owed amount and all', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openAccounts(tester);
    await tap(tester, key('add-account'));
    expect(find.text('New account'), findsOneWidget);
    // The preview under the badge follows the name and type.
    expect(find.text('New account · Cash', findRichText: true), findsOneWidget);

    await tester.enterText(key('account-name'), 'BCA Card');
    await tap(tester, key('type-credit'));
    expect(find.text('Amount owed'), findsOneWidget);
    expect(
      find.text('BCA Card · Credit card', findRichText: true),
      findsOneWidget,
    );
    await tester.enterText(key('opening-balance'), '2350000');
    await tester.pump();
    expect(find.textContaining('It shows as -Rp 2.350.000'), findsOneWidget);
    await tap(tester, key('save-account'));

    expect(find.byType(AccountFormScreen), findsNothing);
    expect(find.text('BCA Card'), findsOneWidget);
    expect(find.text('Credit card'), findsOneWidget);
    expect(find.text('-Rp 2.350.000'), findsOneWidget);
    final card = (await AccountRepository(db).getAll()).last;
    expect(
      (card.type, card.openingBalance, card.iconKey, card.colorValue),
      (AccountType.credit, -2350000, 'credit_card', 0xFFEF6C00),
    );

    // Portfolio: the card lowers the total, and says so.
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Rp 17.650.000'), findsOneWidget);
    expect(find.text('After Rp 2.350.000 owed on BCA Card'), findsOneWidget);
  });

  testWidgetsWithDb('an icon and colour picked by hand are kept', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openAccounts(tester);
    await tap(tester, key('add-account'));
    await tester.enterText(key('account-name'), 'Jago');
    await tap(tester, key('icon-savings'));
    await tap(tester, key('color-Teal'));
    // Changing the type afterwards keeps both.
    await tap(tester, key('type-bank'));
    await tap(tester, key('save-account'));

    final jago = (await AccountRepository(db).getAll()).last;
    expect(
      (jago.type, jago.iconKey, jago.colorValue),
      (AccountType.bank, 'savings', 0xFF00838F),
    );
  });

  testWidgetsWithDb('a blank or taken name is refused', (tester, db) async {
    await startApp(tester, db);
    await openAccounts(tester);
    await tap(tester, key('add-account'));

    await tap(tester, key('save-account'));
    // Under the field, and in the snack bar.
    expect(find.text('Enter a name.'), findsNWidgets(2));
    expect(find.byType(AccountFormScreen), findsOneWidget);

    await tester.enterText(key('account-name'), 'Cash');
    await tester.pump();
    expect(inPage(find.text('Enter a name.')), findsNothing);
    await tap(tester, key('save-account'));
    expect(
      inPage(find.text('You already have an account named "Cash".')),
      findsOneWidget,
    );
    expect(await names(db), ['Cash', 'BCA']);
  });

  testWidgetsWithDb(
    'a Portfolio card opens its form; an opening balance below what was '
    'spent is refused',
    (tester, db) async {
      await TransactionRepository(db).add(
        amount: 9000000,
        accountId: await cashAccountId(db),
        categoryId: await categoryId(db, 'Food & Drinks'),
        occurredAt: DateTime(2026, 12, 18),
      );
      await startApp(tester, db);
      await tap(tester, key('portfolio-account-${await cashAccountId(db)}'));
      expect(find.text('Edit account'), findsOneWidget);
      expect(find.text('10.000.000'), findsOneWidget);

      // The opening balance is locked: tapping it asks first.
      bool locked() =>
          tester.widget<TextField>(key('opening-balance')).readOnly;
      expect(locked(), isTrue);
      await tap(tester, key('opening-balance'));
      expect(find.text('Change the opening balance?'), findsOneWidget);
      expect(
        find.textContaining('Cash shows Rp 1.000.000 now.'),
        findsOneWidget,
      );
      await tap(tester, find.text('Cancel'));
      expect(locked(), isTrue);
      // The Change button asks too; confirming unlocks it.
      await tap(tester, key('change-opening'));
      await tap(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Change'),
        ),
      );
      expect(locked(), isFalse);
      expect(key('change-opening'), findsNothing);

      await tester.enterText(key('opening-balance'), '5000000');
      await tap(tester, key('save-account'));
      expect(
        find.text('Not enough in Cash: this would leave -Rp 4.000.000.'),
        findsOneWidget,
      );
      expect(find.textContaining('Entries already spend more'), findsOneWidget);
      expect(find.byType(AccountFormScreen), findsOneWidget);
      final cash = (await AccountRepository(
        db,
      ).getById(await cashAccountId(db)))!;
      expect(cash.openingBalance, testOpeningBalance);

      // Editing the amount clears the message; enough is saved.
      await tester.enterText(key('opening-balance'), '9000000');
      await tester.pump();
      expect(find.textContaining('Not enough in Cash'), findsNothing);
      await tap(tester, key('save-account'));
      expect(find.byType(AccountFormScreen), findsNothing);
      expect(find.text('Rp 0'), findsOneWidget);
    },
  );

  testWidgetsWithDb('archive asks first, and Restore brings it back', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openAccounts(tester);
    await tap(tester, find.text('BCA'));
    await tap(tester, key('archive-account'));
    expect(find.text('Archive BCA?'), findsOneWidget);
    expect(
      find.textContaining('BCA still holds Rp 10.000.000.'),
      findsOneWidget,
    );

    // Cancel keeps it.
    await tap(tester, find.text('Cancel'));
    expect(await names(db), ['Cash', 'BCA']);

    await tap(tester, key('archive-account'));
    await tap(tester, find.text('Archive'));
    expect(find.byType(AccountFormScreen), findsNothing);
    expect(await names(db), ['Cash']);
    expect(find.text('Archived (1)'), findsOneWidget);

    await tap(tester, key('archived-toggle'));
    expect(find.text('Bank · Rp 10.000.000'), findsOneWidget);
    await tap(tester, find.text('Restore'));
    expect(await names(db), ['Cash', 'BCA']);
    expect(key('archived-toggle'), findsNothing);
  });

  testWidgetsWithDb('the last active account can\'t be archived', (
    tester,
    db,
  ) async {
    await AccountRepository(
      db,
    ).setArchived(await bcaAccountId(db), archived: true);
    await startApp(tester, db);
    await openAccounts(tester);
    await tap(tester, find.text('Cash').first);
    await tap(tester, key('archive-account'));
    await tap(tester, find.text('Archive'));
    expect(find.text('Keep at least one active account.'), findsOneWidget);
    expect(find.byType(AccountFormScreen), findsOneWidget);
  });

  testWidgetsWithDb('dragging ≡ changes the order everywhere', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openAccounts(tester);
    // Flutter (testing): a drag is a press, moves and a release. The list
    // follows the finger frame by frame, so move in small steps with a
    // frame after each, like a real finger.
    final gesture = await tester.startGesture(
      tester.getCenter(key('drag-${await bcaAccountId(db)}')),
    );
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(await names(db), ['BCA', 'Cash']);

    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.byTooltip('Back'));
    // Portfolio follows: BCA's card comes first.
    final bca = tester.getTopLeft(find.text('BCA · Bank'));
    final cash = tester.getTopLeft(find.text('Cash · Cash'));
    expect(bca.dx, lessThan(cash.dx));
  });
}
