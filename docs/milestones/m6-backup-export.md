# M6: Backup and export

> **Status: done** (2026-12-29). Started 2026-12-26, mockups approved the same day; smoke-tested on the Pixel 9 Pro, with nothing to fine-tune.

**Goal:** the owner's data can leave the phone and come back. A **JSON backup** holds everything in the database and can be restored on this phone or a fresh install, which is also how the data moves across when the package ID changes in M1 (D13). A **CSV export** turns entries and transfers into a file a spreadsheet can open. Both live under Settings › Backup & export (D29). Everything stays offline: the owner moves the file themselves (D2).

## Questions asked

1. **Where the files go.** Recommended: Android's own "Save to…" screen (the owner picks Downloads, Drive or another folder, and the file name), and the matching "Open…" screen for restore. Other options: the share sheet, or both.
2. **What a restore does to the data already there.** Recommended: replace everything, all or nothing, after checking the file and confirming. Other options: the same plus a safety copy first, or merging.
3. **What the CSV holds.** Recommended: one file of entries and transfers, for the month shown on Transactions or for everything. Other options: everything only, or one file per table.
4. **Whether M6 includes the v2.0.0 release.** Recommended: no. M6 is backup and export only; then M1 (release pipeline, final package ID), then the release.

## Decided

1. **The save dialog** (Android's Storage Access Framework, through `file_picker`). No storage permission, no share sheet.
2. **Replace everything, with a safety copy first.** Restore reads and checks the whole file before touching anything, then a confirmation shows what's in it (counts and the date it was made). Before replacing, the app writes a backup of the current data into its own storage. Settings then offers **Undo restore**, which restores that copy. One copy is kept (the latest restore's).
3. **CSV: the month shown, or everything.** One file of entries and transfers.
4. **M6 stops at backup and export.** The roadmap row is reworded; the release comes after M1.

### Decided without asking (constraints)

- **The backup carries the schema version** (now 3) and a format version. A backup from an older schema is upgraded in Dart on restore; one from a newer schema (a newer app) is refused with a message, never half-read.
- **Ids are kept** in the backup, so transfers still point at their fee transactions and budgets at their categories. The file is checked before a restore (every id points at a row in the backup, no id twice, a Fees category exists); the restore then deletes children before parents and inserts parents first, with foreign keys on, so the database checks them too.
- **No balance check on restore** (unlike D31's saves): an account the backup has below Rp 0 was already like that on the phone it came from (a delete may leave one there, D31), and a restore must bring back exactly what was saved.
- **The safety copy is staged, then committed**: it's written beside the kept one and renamed over it only once the restore has worked, so a failed restore leaves the earlier copy as it was.
- **Money stays integer rupiah** in both files (D3): the CSV has plain numbers (`15000`, not `Rp 15.000`), so a spreadsheet can sum them. Dates are local time, `2026-12-26 14:30`.
- **Preferences are not in the backup** (the Dark mode switch, D33). The backup is money data only.
- **CSV columns:** date, type (`expense`, `income`, `transfer`), amount, category, account (for a transfer: from and to), fee, note, source. Fields are quoted when they contain a comma, quote or line break (RFC 4180), and the file starts with a UTF-8 byte order mark so Excel reads accented names correctly. A transfer's fee shows on the transfer row, not as a separate expense row.
- **File names:** `trackwize-backup-2026-12-26.json`, `trackwize-2026-12.csv` or `trackwize-all-2026-12-26.csv`, editable in the save dialog.

## Scope

- **In:**
  - Settings row "Backup & export" and its screen: Back up, Restore, Undo restore (only when a safety copy exists), Export CSV (this month or everything)
  - the backup format: a versioned JSON document of every table, as plain Dart with round-trip tests
  - restore: parse, check, confirm, safety copy, replace in one drift transaction, undo
  - CSV export as plain Dart with tests
  - the `file_picker` package for the save and open dialogs, and `path_provider` for the safety copy
- **Out:**
  - the v2.0.0 release and M1's release pipeline
  - automatic or scheduled backups, cloud sync, encryption or a password on the backup
  - importing CSV, merging a backup into existing data
  - backing up preferences

## Tasks

- [x] Ask the open questions; record the answers under "Decided"
- [x] Mockups (HTML, on the existing canvas, page "M6 Backup · Monochrome"), light and dark: Settings with a Data section; Backup & export (typical, never backed up, just backed up, after a restore, file refused); the restore and undo confirmations (backup vs this phone, entries an undo would lose). Approved by the owner, including the choices made without asking: the last backup's date is kept in preferences (not in the backup); success shows on the screen (the card updates, the Undo card appears), never as a snack bar, which stays for problems (D24); the Undo card stays until an undo or the next restore.
- [x] Backup format (domain, plain Dart): `toJson` / `fromJson` for every table, format and schema versions, checks (missing fields, bad ids, newer schema), with tests
- [x] Backup repository: read everything into a backup; replace everything from a backup in one transaction (ids kept, foreign keys checked), with tests against an in-memory database
- [x] Safety copy and undo: write the current data to app storage before a restore, restore from it, with tests
- [x] CSV export (domain, plain Dart): rows for entries and transfers, escaping, BOM, a month or everything, with tests
- [x] Add `file_picker` (dialogs) and `path_provider` (the safety copy's folder); a small `FileStore` wrapper so screens and tests don't touch the plugin directly
- [x] Settings row + Backup & export screen + restore confirmation + widget tests. Chosen without asking: an export row reads "Saved as <file>" after a save (success on the screen); a row with nothing to export is greyed out; the undo warning counts entries and transfers
- [x] Phone: smoke test on the Pixel 9 Pro (back up the owner's real data, restore it, undo, export a month and open it in Sheets)
- [x] Phone: the owner fine-tunes (nothing to change)
- [x] Decisions added to `docs/decisions.md` (D37–D41)
- [x] `CHANGELOG.md`, checklist ticked, roadmap row ✅

## When the phone is needed

Not for the mockups or the plain-Dart parts. Needed for the save and open dialogs (they're Android screens, so widget tests use a fake `FileStore`), and for the smoke test on the owner's real data. Back up the real data first, before trying a restore on the phone.

## Test plan

- Round trip: a database with every kind of row (archived accounts and categories, transfers with and without fees, budgets with a cleared row, notes with commas, quotes and emoji) → backup → JSON → restore into an empty database gives the same rows, ids and balances.
- Refusals: not JSON, JSON that isn't a Trackwize backup, a newer schema, a missing field, a transfer pointing at a missing account. The database is unchanged after each.
- Restore is all or nothing: a failure part-way rolls back, and the safety copy is untouched.
- Undo restore brings back the data from before the restore.
- CSV: headers, a row per entry and per transfer, the fee on the transfer row, escaping, the BOM, one month vs everything, an empty month.
- Widget tests through `ProviderContainer` overrides and a fake `FileStore`: the screen with and without a safety copy, the confirmation, a refused file, success and error snack bars, light and dark.
- `flutter analyze` 0 issues, `flutter test` passes, locally and in CI.
- Smoke test on the Pixel 9 Pro.

## Flutter concepts this phase will introduce

- `dart:convert`: `jsonEncode` / `jsonDecode` and `utf8`, and hand-written `toJson` / `fromJson` (like `serde` without the derive)
- Checking untrusted input with Dart 3 patterns (`switch` on a `Map` shape, `case {'version': int v}`)
- A Flutter plugin that opens a native Android screen (`file_picker`), and wrapping it behind an interface so tests use a fake
- `Uint8List` for the bytes of a file, and where an app may keep its own files (`path_provider`'s documents directory)
- A drift transaction that deletes and re-inserts every table with fixed ids, in foreign-key order, and a generic helper over drift's `TableInfo<T, R>`
- `showDialog` for a confirmation that returns a value, and `async` work with a busy state on a button
