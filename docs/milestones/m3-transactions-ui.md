# M3: Transactions UI

> **Status: done, in review.** Everything below is built, tested and tried on the Pixel 9 Pro.
> Mockups: https://claude.ai/artifact/2KnWG7TJnbwLyzeTSkLfoy (pages "Option 4 · Monochrome", "M3 additions" and "M3 fine-tuning"). Build only what they show (D12).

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
5. **Visual direction: Option 4, "Monochrome"** (chosen from 5 options on the [mockup canvas](https://claude.ai/artifact/2KnWG7TJnbwLyzeTSkLfoy#page-opt4)).
   - **Palette and roles:**
     - `#050505` near-black: dark-mode background; text and buttons in light mode
     - `#242424`: cards, the header card, the floating bottom bar (dark in both modes)
     - `#EAE6E1` warm off-white: dark-mode text and buttons (black text on them)
     - `#8B8589` warm grey: secondary text and icons (lightened slightly on cards, to stay readable)
   - **Colour only where it means something:** red for money out, green for money in, and a small tint on each category icon (kept so M4's charts can tell categories apart).
   - **Theme: follow the phone.** Light mode: warm near-white background, white cards, black buttons; the header card and bar stay dark.
   - **Font:** Inter, bundled as an asset (no runtime download, D2).
   - **Layout ("modern"), the same in all 5 options:** a large net-for-the-month figure with Income and Spent cards below it; each day's rows grouped in one rounded card; tinted rounded-square category icons; a floating pill bottom bar where only the active tab shows its label; a pill Expense / Income / Transfer switch; a large centred amount; account and date as chips; delete confirmed in a bottom sheet.
   - **Changing the palette later** is cheap: the colours live only in `lib/core/theme/`. Option 5 (the same, plus `#E5C158` gold on the + button, Save and selected states) is the known alternative.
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
- [x] Mockups (HTML artifact) for each screen and state, light and dark: empty month, typical month, long list, form errors, transfer with fee, delete confirmation, Portfolio. The owner approved Option 4.
- [x] Schema v2: account `iconKey` + `colorValue`, migration + migration test, BCA seeded (D20, D21)
- [x] Add `go_router`; navigation shell (Transactions, Tracker, Portfolio)
- [x] Theme from the Option 4 palette, light + dark, Inter bundled (`lib/core/theme/`, D22)
- [x] Riverpod providers for the screens (month list, categories, accounts, balances)
- [x] Transaction list screen + widget tests
- [x] Add/edit form (expense, income, transfer, description) + widget tests
- [x] Delete with confirmation bottom sheet + test
- [x] Clearer form errors: a snackbar naming what's missing, a warning icon on each message, scroll and focus to the first problem (added after the owner tried the form) + tests
- [x] Select to delete: long-press a row to select, tap more, delete them after one confirmation (added after the owner tried the form) + tests
- [x] Portfolio tab (balances) + widget test. The Settings gear waits for M5, since there is no Settings screen yet.
- [x] Phone: first on-device database check (`integration_test/database_on_device_test.dart`, passed on the Pixel 9 Pro)
- [x] Phone: the owner fine-tunes the screens (mocked up first, then built: smaller summary card, month picker, coloured share bar)
- [x] Decisions added to `docs/decisions.md` (D23–D26)
- [x] `CHANGELOG.md`, checklist ticked, roadmap row ✅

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
