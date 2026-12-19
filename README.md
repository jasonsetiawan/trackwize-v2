# Trackwize V2

Trackwize V2 is an offline-first personal accountant for Android, built with Flutter. You log your day-to-day transactions and it turns them into a monthly financial report, so you can see where your money goes.

This is the second generation of Trackwize, rebuilt from scratch.

## Status

🚧 In development. Active work happens on the `develop` branch. `main` only receives tested releases.

## Planned features

- Quick manual entry of income and expenses (IDR)
- Categories, with optional monthly budgets
- Monthly report: totals, spending by category, daily trend, month-over-month comparison
- CSV export and full backup/restore to a file. No account and no cloud: your data stays on your phone.
- Later: receipt photo OCR (on-device) and bank/e-wallet notification capture

## Tech

- Flutter (Android first)
- Riverpod for state management
- Drift (SQLite) for local storage
- fl_chart for charts

## Development

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

On the `develop` branch:
- `CLAUDE.md` covers conventions, the branching workflow and the definition of done.
- `docs/` holds the product brief, roadmap and decision log.
