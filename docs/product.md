# Product brief: Trackwize V2

## Why it exists

Jason wants a personal accountant: log day-to-day money in and out, then get a monthly financial report that answers **"where did my money go?"**.

V2 is a from-scratch rewrite of the first Trackwize app. Nothing is reused from V1's code.

## Who uses it

One person, on one Android phone (currently a Pixel 9 Pro). There are no accounts, no sharing and no server.

## What the monthly report must answer

1. How much came in, how much went out, and what's the net for the month?
2. Which categories took the most money (amount and % of spending)?
3. How did spending move across the month (day by day)?
4. Compared with last month: what went up, and what went down?
5. (M5) Am I within budget for each category?

Alongside the report, the app shows each account's balance and the total across all accounts.

The report is the product. Entry screens exist to feed it, so they must be fast: adding a transaction should take only a few seconds.

## Features by milestone

See [roadmap.md](roadmap.md) for status.

- **MVP (M0–M6):**
  - manual entry of income and expenses
  - accounts (cash, bank, e-wallet, credit card, receivable) with live balances, and transfers between them. A transfer is never income or spending; its fee is (D16).
  - categories, with optional budgets
  - the monthly report with charts
  - CSV export
  - JSON backup and restore
- **Later:**
  - M7: receipt photo OCR, on-device, producing a prefilled form
  - M7b: assets (USD deposito, digital gold, mutual funds) held in units and valued in rupiah at a price the owner updates. No investments before then, so none in the MVP.
  - M8: AI entry, where a sentence such as "Fried chicken for dinner 15000 cash" becomes a transaction (Gemini)
  - M9: capture from bank and e-wallet notifications, via a review queue (nothing is saved without confirmation)

## Constraints

- **Offline-first and private.** All data stays in a local SQLite database on the phone. No network calls for app features. Backup is a file the user moves themselves. (M7b's automatic prices and M8's AI entry would each need an exception, decided in that milestone.)
- **Single currency: IDR.** Stored as integer rupiah and shown as `Rp 1.250.000`.
- **Android first.** Other platforms are not planned. Don't add iOS, web or desktop folders.
- **Locale:** Indonesia (`id_ID`) for number and date formatting. The UI language is English for now.

## Non-goals (don't build unless the roadmap changes)

- Cloud sync, user accounts, multi-device
- Multi-currency or exchange rates, and investment or portfolio tracking, until M7b (assets)
- Bank API integrations (AI entry in M8 and notification capture in M9 are the planned automatic inputs)
- Ads, analytics, telemetry
