# Trackwize V2

Trackwize V2 is an offline-first personal accountant for Android, built with Flutter. You log your day-to-day transactions and it turns them into a monthly financial report, so you can see where your money goes.

This is the second generation of Trackwize, rebuilt from scratch.

## Status

🚧 In development. Active work happens on the `develop` branch. `main` only receives tested releases.

## Planned features

- Quick manual entry of income and expenses (IDR)
- Categories, with optional monthly budgets
- Monthly report: totals, spending by category, daily trend, month-over-month comparison
- CSV export and full backup/restore to a file. No account and no cloud sync: your data stays on your phone.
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

## License

Copyright (C) 2026 jasonsetiawan

Trackwize is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3 of the License only (`GPL-3.0-only`).

Trackwize is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the [GNU General Public License](LICENSE) for more details.

In short: you may use, study, change and share Trackwize, and you may charge for copies. Anything you distribute that is based on it, as source or as an app, must also be released under GPL-3.0 with its complete source code and this copyright notice. You can't turn it into a closed-source app.

The bundled Inter font has its own license, the SIL Open Font License 1.1 ([assets/fonts/inter/OFL.txt](assets/fonts/inter/OFL.txt)). Each Dart package the app depends on keeps its own license.
