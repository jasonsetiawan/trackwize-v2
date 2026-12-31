# Changelog

All notable changes to Trackwize V2 are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- Licensed under the GNU General Public License v3.0 only (`LICENSE`), copyright jasonsetiawan, with a License section in the README.
- Flutter Android app shell: theme, placeholder home screen, widget test.
- Strict analyzer and lint settings.
- Claude Code project setup:
  - CLAUDE.md and `.claude/rules/flutter.md`
  - workflow skills
  - a `dart format` hook
  - the Dart MCP server
- CI on GitHub Actions: format check, analyze, tests with coverage, debug APK build.
- Dependabot for pub packages and GitHub Actions, plus a PR template.
- Project docs: product brief, roadmap, decision log, workflow, journal.
- Local database (drift, schema v1): accounts, categories, transactions and transfers, seeded on first open with default categories (incl. Snacks, Fees, Interest) and a Cash account.
- Repositories with validation: transactions take their kind from the category; transfers keep an optional fee as a linked Fees expense, updated in one SQL transaction.
- Live account balances and total wealth.
- Monthly report queries: income, spending and net; spending by category with shares; daily spending; change per category from the previous month.
- `formatRupiah` (`Rp 1.250.000`), `Month` (calendar month range), Riverpod providers and `ProviderScope`.
- Database schema v2: each account has an icon and a colour, set from its type (cash, bank, e-wallet). A v1 database upgrades in place and keeps its rows; the upgrade is tested against a frozen copy of the v1 schema.
- A BCA bank account is seeded beside Cash on a new install (until account management arrives in M5).
- Monochrome theme (the approved M3 design), light and dark, following the phone's setting. Inter font bundled in the app. Tests check that every text colour is readable (contrast ≥ 4.5:1).
- Navigation (`go_router`): a floating bottom bar with three tabs, Transactions, Tracker and Portfolio, each keeping its own place (TalkBack can switch them too); a + button on Transactions opens the entry form full-screen. The tabs and the form are placeholders until their screens are built.
- On-device database test (`integration_test/`): a real database file on the phone is seeded, saved to and reopened, and the v1 → v2 upgrade runs on Android's SQLite. First passed on the Pixel 9 Pro.
- Data for the M3 screens: the selected month (steps back and forward), that month's entries grouped by day with day totals, the month summary, accounts, categories by kind and balances. A transfer's fee shows inside the transfer row instead of as a separate expense.
- Transactions screen: month switcher (‹ › step one month; tapping the title opens a month picker to jump to any month and year, with a "This month" button), a compact card with the month's net, income and spending (made smaller after the owner tried it), and the month's entries in day cards whose headers (Today, Yesterday, Fri, 18 Dec, with the day's total) stick while scrolling. Transfers show their fee inside the row. An empty month says so.
- Add / edit form: Expense, Income or Transfer; a large amount that groups thousands as you type (`25.000`); an optional description; a category grid; account and date chips. It starts on the last account used. Transfers pick From and To accounts and an optional fee. Missing fields are named under them. Tapping a row in the list opens it for editing, and after saving, the list shows the month of the entry.
- Delete: the edit form has a trash button that asks first, in a bottom sheet that says what goes ("Lunch, Rp 25.000 from Cash on 20 Dec. This can't be undone."). Deleting a transfer deletes its fee too.
- Clearer form errors: Save pops up a message above the button naming what's missing ("Enter an amount above 0 and pick a category"). Snackbars across the app are rounded and carry a hint of red, since they report problems. The messages under the fields get a warning icon and bolder text. Save also scrolls to the first problem if it's off screen, and opens the keyboard on the amount if that's missing.
- Select to delete: long-press a row in the list to start selecting, tap more rows to add or remove them, then delete them all after one confirmation ("Delete 2 entries?", naming them and their total). Transfers take their fees with them, and the batch is all or nothing. ✕ or the back gesture stops selecting; the + button hides meanwhile.
- Portfolio tab: the total balance across all accounts, a bar in each account's own colour showing how it is spread over the accounts holding money, with a legend ("● BCA 95%"), and a card per account with its badge, type and live balance. Read-only; the gear for Settings comes with account management in M5.
- Tracker tab, the monthly report, for the same month as Transactions (picking a month on one tab moves the other):
  - the month's net, income and spending card
  - spending by category: a donut of the top 5 categories in their own colours, with the month's total in the middle and the rest as one grey slice; below it the same top 5 with amounts, percents (adding up to 100) and share bars, and an "N more categories" row that opens the rest
  - day by day: a bar per day, true to scale, with a dashed line for the daily average; tap a bar to see that day's total; days still to come are dashed outlines
  - compared with last month: "Spent 12% more than October", then the three categories that went up most and the three that went down most, with "Show all" for the rest. While a month is in progress it's compared with the same days of last month ("1–22 Nov").
  - a month with no spending says "Nothing to report yet"
- `fl_chart` for the Tracker's charts.
- A credit card account type: its balance is what's owed, shown negative, and it lowers the total. Paying the bill is a transfer from the bank.
- A receivable account type, for money someone owes you: lending is a transfer into it, being paid back a transfer out. It counts in the total. Its handshake icon takes Star's place in the icon grid.
- Account data for M5a's screens: editing an account (name, type, opening balance, icon, colour), saving a new order, and archive rules (any balance; never the last active account). The account form's 12 icons and 10 colours.
- A delete preview: which accounts deleting one or several entries would push below Rp 0, for the delete sheet's warning.
- Settings, from a gear on Portfolio: Manage › Accounts ("2 active · 1 archived"), Appearance › Dark mode (a springy switch whose thumb squashes as it moves; the choice is remembered, and until it's first flipped the app follows the phone) and About (the app's version).
- Settings › Accounts: every active account with its type and balance; drag ≡ to change the order used everywhere; Add account; an Archived (N) section with Restore.
- The account form (add and edit): name, type, opening balance (or "Amount owed" for a credit card), 12 icons and 20 colours, with a live preview. Every colour keeps the badge's white icon readable (a test checks contrast ≥ 3:1). A new account takes its type's icon and colour until you pick others. A saved account's opening balance is locked: tapping it, or its Change button, first asks, saying what the account shows now and that every balance since moves with it. Archive is the button at the top right, with a confirmation that says what the account still holds. Tapping an account on Portfolio opens its form.
- Transfers: a swap button between From and To reverses the transfer, keeping the amount and fee. Picking for one side the account the other side has swaps the two, so a transfer can't name the same account twice.
- Portfolio says what's owed on credit cards under the total ("After Rp 2.350.000 owed on BCA Card").
- A blocked save says why, under the amount and in the snack bar ("Cash only has Rp 257.000. Lower the amount or pick another account."), and outlines the account in red.
- The delete sheet warns, one line per account, when a delete would leave an account below Rp 0 ("BCA would go to -Rp 1.250.000"), for one entry or several.
- Database schema v3: a `budgets` table. Each row is a category's monthly amount starting from a month (a row with no amount ends the budget), so changing a budget never rewrites past months. A v2 database upgrades in place; the upgrade is tested against a frozen copy of the v2 schema and on the phone.
- Settings › Categories ("12 expense · 5 income · 7 budgets"): an Expense / Income switch, drag ≡ to reorder (the pickers follow), Add category, and an Archived (N) section with Restore.
- The category form (add and edit): name, kind (fixed once saved), 24 icons and 20 light colours with a live preview, and a "Monthly budget" for an expense category. A budget change applies from this month; earlier months keep theirs. Archive asks first and says how many entries keep the category. Fees can be renamed, recoloured and budgeted, but not archived. Names are unique across both kinds.
- A Budgets card on the Tracker, under the summary: one bar per budgeted category ("Rp 250.000 of Rp 300.000 · 83%", "Rp 50.000 left"), red with "Rp 50.000 over" once over, over-budget rows first, and a total. In the month in progress a tick marks today's share of the month; a bar past it is spending faster than the month. Edit opens Settings › Categories; with no budgets the card offers to set one.
- Backup format (M6): every table as one versioned JSON document (`trackwize-backup`, format 1, schema 3), ids kept, dates as Unix seconds. Reading a file checks all of it first: not a backup, from a newer app, or damaged (a missing or mistyped field, an id pointing nowhere, no Fees category) are each refused before anything changes.
- Restore replaces the whole database in one SQL transaction, all or nothing. It first keeps a safety copy of what was there in the app's private storage, so the latest restore can be undone once.
- CSV export (M6): the entries and transfers of a month, or of all time, oldest first, one row each (date, type, amount, category, account, to account, fee, note, source). Amounts are plain whole rupiah so spreadsheets can sum them; a transfer's fee sits on its row rather than as a separate Fees expense. RFC 4180 quoting, CRLF lines and a UTF-8 byte order mark for Excel.
- Settings › Backup & export (M6): back up everything to a .json file through Android's save dialog, restore one after a sheet comparing it with the phone, undo the latest restore, and export the month shown on Transactions or everything as CSV. Settings › Data shows when the last backup was made, kept in the phone's settings rather than in the backup. Refused or damaged files get a red snack bar; nothing changes.
- Release pipeline (M1): release builds are signed with the owner's upload key (read from a gitignored `android/key.properties`). A `v*` tag on `main` runs `release.yml`, which checks the tag against `pubspec.yaml`, builds the signed APK, checks its certificate, and publishes a GitHub Release with `trackwize-vX.Y.Z.apk`, its SHA-256 and the CHANGELOG section as notes. Pull requests that touch the release setup run it as a dry run that uploads the APK as an artifact.
- `tool/release_check.dart`: the tag and version check and the release-notes cutter, with unit tests.
- A `release` Claude Code skill: a version PR into `develop`, the release PR into `main`, then the tag.

### Changed

- CI generates drift code with `build_runner` before analyzing and testing; generated `*.g.dart` files are no longer committed.
- Month-over-month changes per category are computed over a comparison window: the whole month before for a finished month, the same days for the month in progress.
- The "percents add up to 100" rounding (largest remainder) is shared by Portfolio's share bar and the Tracker's category list.
- The account form's section, choice, icon-grid and colour-grid widgets moved to `lib/core/widgets/form_parts.dart`, shared with the category form.

### Fixed

- Only a credit card may go below Rp 0. Saving an entry, a transfer (amount plus fee) or an account change that would leave another account below Rp 0 is refused and changes nothing; the check runs in the same SQL transaction as the save. An account already below Rp 0 can still be changed, as long as it doesn't get lower. Deleting is never blocked.
