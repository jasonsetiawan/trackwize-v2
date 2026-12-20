# M3: Transactions UI

> **Status: questions answered (see "Decided"). Next: the mockups.**
> Write no UI code until the owner approves the mockups (D12).

**Goal:** the first real screens. Log an expense, income or transfer in a few seconds, and see the month's entries grouped by day. Built on the M2 data layer.

## Open questions for the owner

Each has a recommended default. "Defaults are fine" plus an accent colour is a complete answer.

1. **Adding accounts before M5.** The app starts with only Cash, and account management is planned for M5. Without a way to add BCA or GoPay, no real transfers are possible until M5.
   - Default **(A):** pull a minimal "Add account" (name, type, opening balance) into M3. Rename and archive stay in M5.
   - Alternative (B): M3 ships with Cash only, and transfers wait for M5.
2. **App layout (navigation shell)**, decided once and reused by M4 and M5.
   - Default: a bottom bar with 3 tabs: **Transactions**, **Report** (M4, placeholder until then), **Accounts** (M5; holds settings). A **+** button opens the add form.
3. **Add form.** Target: an entry in a few seconds.
   - Default: one form with a switch at the top: **Expense / Income / Transfer**.
   - **Amount** first, with the number keyboard opening immediately.
   - **Category** as a grid of icons, one tap.
   - **Account** remembers the last one used.
   - **Date** defaults to today and can be changed. **Note** is optional.
   - **Transfer mode** swaps the category grid for from → to accounts and an optional fee.
4. **Transaction list.**
   - Default: one month at a time, grouped by day with each day's total. A month switcher at the top, and the month's income and spending in a header.
   - **Transfers** appear as neutral rows ("BCA → GoPay, Rp 1.000.000"), neither red nor green.
   - **A transfer's fee** is shown inside its transfer row ("+ Rp 2.500 fee"), not as its own row. Tapping it opens the transfer (D16: a fee is only edited through its transfer).
   - **Delete** happens immediately, with an **Undo** snackbar. No confirmation dialog.
5. **Visual direction.**
   - Accent colour: the owner's choice (ask). Red and green are used only for money out and in.
   - Theme: light, dark, or follow the phone. Default: follow the phone.
   - Any app whose look the owner likes, as a reference? (optional)
   - Category icons and colours are placeholders from M2's seed; the mockup shows them for the owner to adjust.
6. **Out of scope unless the owner wants it:** search and filters, recurring transactions, receipt photos (M7).

## Decided

1. **Accounts:** no "Add account" screen in M3 (that's still M5). The seed creates **Cash** (cash) and **BCA** (bank), both starting at 0. Opening balances come with account management in M5.
   - **Account visuals:** each account gets an **icon + colour**, shown as a coloured circle. No real bank logos (they're trademarked image assets). This needs two new columns on `accounts` (`iconKey`, `color`) and a Drift schema migration v1 → v2. The seed sets the values; the picker for them comes with M5.
2. **Navigation:** a bottom bar with 3 tabs, **Transactions**, **Tracker** (the report, a placeholder until M4) and **Portfolio** (each account's balance; account management in M5). A **+** button opens the add form. Settings go behind a gear icon on Portfolio.
3. **Add form:** the default, plus a **Description** field. This is the existing `note` column, labelled "Description" in the UI, placed under the amount and shown on the list row. No schema change.
4. **List:** the default, except **delete asks for confirmation** (a dialog). No Undo snackbar.
5. **Visual direction:** a palette of 4 colours, using the 60-30-10 rule:
   - `#1B262C` dominant (60%): background in dark mode
   - `#0F4C75` secondary (30%): cards, bars, surfaces
   - `#3282B8` accent (10%): buttons, selected state, the + button
   - `#BBE1FA` light: text and highlights in dark mode, the tinted background in light mode
   - **Theme: follow the phone.** Light mode maps the same 4 colours the other way round. The mockup shows both modes.
   - Red and green are used only for money out and in.
   - **Swapping the palette:** the 4 colours sit in one place (`lib/core/theme/`), so a new 4-colour combination is a 4-line change. The mockup lets the owner paste a different 4 colours to try one out.
6. **Out of scope:** search and filters, recurring transactions, receipt photos (M7).

## Scope

- **In:**
  - schema v2: `iconKey` and `color` on accounts, plus the migration and its test; BCA in the seed
  - `go_router` navigation shell: Transactions, Tracker (placeholder), Portfolio
  - transaction list for a month, grouped by day, with month switcher and header totals
  - add / edit / delete (with confirmation) for income and expense transactions
  - add / edit / delete for transfers, with optional fee
  - category picker
  - account picker
  - Portfolio tab: each account's balance (read-only)
  - validation errors shown from `ValidationException`
  - light and dark theme from the 4-colour palette, following the phone
- **Out:**
  - Tracker report screen (M4)
  - add account, category management, account rename and archive, budgets (M5)
  - export and backup (M6)

## Tasks

- [x] Ask the open questions; record the answers under "Decided"
- [ ] Mockups (HTML artifact) for each screen and state, light and dark: empty month, typical month, long list, form errors, transfer with fee, delete confirmation, Portfolio. The owner approves before any code.
- [ ] Schema v2: account `iconKey` + `color`, migration + migration test, BCA seeded
- [ ] Add `go_router`; navigation shell (Transactions, Tracker, Portfolio)
- [ ] Theme from the 4-colour palette, light + dark (`lib/core/theme/`)
- [ ] Riverpod providers for the screens (month list, categories, accounts, balances)
- [ ] Transaction list screen + widget tests
- [ ] Add/edit form (expense, income, transfer, description) + widget tests
- [ ] Delete with confirmation dialog + test
- [ ] Portfolio tab (balances) + widget test
- [ ] Phone: first on-device database check, then the owner fine-tunes with hot reload
- [ ] Decisions added to `docs/decisions.md`
- [ ] `CHANGELOG.md`, checklist ticked, roadmap row ✅

## When the phone is needed

Not for the questions or the mockups. It's needed once the first screen runs: for the first on-device database check (M2 skipped it), then for hot-reload fine-tuning. Chrome is not an option: the app is Android-only (D1) and the database works differently on web.

## Test plan

- Widget tests with an in-memory database through a `ProviderContainer` override (the pattern from M2's `database_provider_test.dart`).
- States covered: empty month, typical month, long list (scrolling), validation errors, transfer with fee, delete confirmation, light and dark theme.
- Migration test: a v1 database upgrades to v2, keeps its rows, and accounts get an icon and colour.
- `flutter analyze` 0 issues, `flutter test` passes, locally and in CI.
- Smoke test on the Pixel 9 Pro.

## Flutter concepts this phase will introduce

- `ConsumerWidget` / `ConsumerStatefulWidget`, `StreamProvider`, `.family` providers (per month)
- `go_router`: routes, `StatefulShellRoute` for bottom tabs, passing ids to an edit screen
- Forms: `TextEditingController`, `Form` + validators, `dispose`, the number keyboard
- Lists: `ListView.builder`, sticky day headers, `showDialog` for the delete confirmation
- Drift schema migrations (`schemaVersion`, `MigrationStrategy.onUpgrade`)
- `ThemeData` / `ColorScheme` for light and dark, `ThemeMode.system`
- `showDatePicker`, bottom sheets for pickers
- Checking `mounted` after `await`
