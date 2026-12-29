import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/presentation/account_form_screen.dart';
import 'package:trackwize/features/accounts/presentation/accounts_screen.dart';
import 'package:trackwize/features/accounts/presentation/portfolio_screen.dart';
import 'package:trackwize/features/backup/presentation/backup_screen.dart';
import 'package:trackwize/features/categories/presentation/categories_screen.dart';
import 'package:trackwize/features/categories/presentation/category_form_screen.dart';
import 'package:trackwize/features/report/presentation/tracker_screen.dart';
import 'package:trackwize/features/settings/presentation/settings_screen.dart';
import 'package:trackwize/features/shell/presentation/app_shell.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transactions/presentation/entry_form_screen.dart';
import 'package:trackwize/features/transactions/presentation/transactions_screen.dart';

/// Every screen's address, so no code types a path by hand.
abstract final class AppRoutes {
  static const transactions = '/transactions';
  static const tracker = '/tracker';
  static const portfolio = '/portfolio';

  /// The add form, opened over the tabs (bottom bar hidden).
  static const newEntry = '/entry/new';

  /// The same form, editing a saved entry: `/entry/transaction/42`.
  static String editEntry(EntryRef entry) =>
      '/entry/${entry.type.name}/${entry.id}';

  /// Settings, from the gear on Portfolio, over the tabs.
  static const settings = '/settings';

  /// Settings › Accounts: the list, reorder, archived.
  static const accounts = '/settings/accounts';

  /// The account form, for a new account.
  static const newAccount = '/settings/accounts/new';

  /// The account form, editing account [id] (also from a Portfolio card).
  static String editAccount(int id) => '/settings/accounts/$id';

  /// Settings › Categories: expense and income lists, reorder, archived.
  static const categories = '/settings/categories';

  /// The category form, for a new category of [kind] (it can be switched).
  static String newCategory(CategoryKind kind) =>
      '/settings/categories/new?kind=${kind.name}';

  /// The category form, editing category [id].
  static String editCategory(int id) => '/settings/categories/$id';

  /// Settings › Backup & export.
  static const backup = '/settings/backup';
}

/// The app's single router. A provider, so it is created once and tests get
/// a fresh one per `ProviderScope`.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter();
  ref.onDispose(router.dispose);
  return router;
});

// Flutter (go_router): screens are addressed by path, like a web app
// (`/transactions`), instead of pushing widget objects by hand. That keeps
// navigation in one table here, and makes "open entry 42" a plain string.
GoRouter createAppRouter() {
  // The navigator that covers the whole screen. Routes on it (the add form)
  // are drawn above the shell, so the bottom bar is hidden there.
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: AppRoutes.transactions,
    routes: [
      // Flutter (go_router): a StatefulShellRoute draws a shared frame (our
      // bottom bar) around several branches, one per tab. Each branch keeps
      // its own navigation stack and scroll position while you visit other
      // tabs, like browser tabs. `indexedStack` keeps all three alive and
      // shows one.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tracker,
                builder: (context, state) => const TrackerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.portfolio,
                builder: (context, state) => const PortfolioScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.newEntry,
        parentNavigatorKey: rootKey,
        // Slides up like a sheet, with a close (×) button instead of back.
        pageBuilder: (context, state) => const MaterialPage(
          fullscreenDialog: true,
          child: EntryFormScreen(),
        ),
      ),
      GoRoute(
        path: '/entry/:type/:id',
        parentNavigatorKey: rootKey,
        // An address that doesn't name an entry goes back to the list.
        redirect: (context, state) =>
            _entryRef(state) == null ? AppRoutes.transactions : null,
        pageBuilder: (context, state) => MaterialPage(
          fullscreenDialog: true,
          child: EntryFormScreen(editing: _entryRef(state)),
        ),
      ),
      // Flutter (go_router): `routes` inside a GoRoute nest paths, so
      // `accounts` lives at /settings/accounts. `context.push` puts only the
      // named page on the stack, so a Portfolio card can open an account's
      // form directly and back returns to Portfolio.
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'accounts',
            parentNavigatorKey: rootKey,
            builder: (context, state) => const AccountsScreen(),
            routes: [
              GoRoute(
                path: 'new',
                parentNavigatorKey: rootKey,
                pageBuilder: (context, state) => const MaterialPage(
                  fullscreenDialog: true,
                  child: AccountFormScreen(),
                ),
              ),
              GoRoute(
                path: ':id',
                parentNavigatorKey: rootKey,
                redirect: (context, state) =>
                    _idParam(state) == null ? AppRoutes.accounts : null,
                pageBuilder: (context, state) => MaterialPage(
                  fullscreenDialog: true,
                  child: AccountFormScreen(accountId: _idParam(state)),
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'categories',
            parentNavigatorKey: rootKey,
            builder: (context, state) => const CategoriesScreen(),
            routes: [
              GoRoute(
                path: 'new',
                parentNavigatorKey: rootKey,
                // Flutter (go_router): `?kind=income` is a query parameter,
                // read from `state.uri`, like a URL's query string.
                pageBuilder: (context, state) => MaterialPage(
                  fullscreenDialog: true,
                  child: CategoryFormScreen(
                    newKind:
                        state.uri.queryParameters['kind'] ==
                            CategoryKind.income.name
                        ? CategoryKind.income
                        : CategoryKind.expense,
                  ),
                ),
              ),
              GoRoute(
                path: ':id',
                parentNavigatorKey: rootKey,
                redirect: (context, state) =>
                    _idParam(state) == null ? AppRoutes.categories : null,
                pageBuilder: (context, state) => MaterialPage(
                  fullscreenDialog: true,
                  child: CategoryFormScreen(categoryId: _idParam(state)),
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'backup',
            parentNavigatorKey: rootKey,
            builder: (context, state) => const BackupScreen(),
          ),
        ],
      ),
    ],
  );
}

/// The `:id` path parameter as a number (an account's or a category's).
int? _idParam(GoRouterState state) =>
    int.tryParse(state.pathParameters['id'] ?? '');

// Flutter (go_router): `:type` and `:id` in a path are parameters, read from
// `state.pathParameters`, like route captures in a web framework.
EntryRef? _entryRef(GoRouterState state) =>
    EntryRef.tryParse(state.pathParameters['type'], state.pathParameters['id']);
