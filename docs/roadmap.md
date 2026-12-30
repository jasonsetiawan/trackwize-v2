# Roadmap

**Current phase:** M1 (release pipeline) is in progress on `milestone/m1-release-pipeline`. Next is the **v2.0.0 release** (`develop` → `main`). M1 was moved to just before the release, at the owner's request.

Each milestone, or sub-phase, gets its own `milestone/<slug>` branch off `develop` and its own PR into `develop`. Plan and checklist for each phase: `docs/milestones/<slug>.md`.

Status: ✅ done (merged), 🚧 in progress / in review, ⏳ next, 💤 later.

A phase's PR sets its own row to ✅ in its last commit, so the status is right once the owner merges.

| # | Branch / slug | Scope | Status |
|---|---|---|---|
| M0 | `m0-bootstrap` | Flutter scaffold, lints, CLAUDE.md and docs, Claude Code skills and hook, Dart MCP, CI, Dependabot | ✅ |
| M1 | `m1-release-pipeline` | Release signing (`key.properties`, gitignored), `release.yml` (tag → signed APK on GitHub Releases), `release` skill (develop → main), final package ID (D13) | 🚧 |
| M2 | `m2-data-layer` | Drift schema (accounts, categories, transactions incl. `source`/`rawPayload`, transfers), account balances, seeded categories, repositories, monthly aggregation queries, unit tests. Adds Riverpod and build_runner to CI. | ✅ |
| M3 | `m3-transactions-ui` | Mockup first. Transaction list grouped by day, add/edit/delete form (expense, income, transfer with fee), category and account pickers, `go_router`; Portfolio balances; select to delete; month picker | ✅ |
| M4 | `m4-monthly-report` | Mockup first. Totals (reusing M3's month picker), spending-by-category chart, daily trend, month-over-month comparison (`fl_chart`) | ✅ |
| M5a | `m5a-accounts` | Mockup first. Account management (add, edit, archive, opening balances, icon and colour). A **credit** account type (credit card) and a **receivable** type (money owed to you). Fix found in M3: only a credit account may go below Rp 0. Saving an entry (add, edit, transfer amount + fee) that would leave a non-credit account negative is blocked with a message. Deleting one that would (e.g. the salary that paid for later expenses) is still allowed, but the delete sheet warns first: "Cash would go to −Rp 25.000". Fine-tuned on the phone: opening-balance lock, transfer swap, 20 colours, a Dark mode switch in Settings. | ✅ |
| M5b | `m5b-categories-budgets` | Mockup first. Category management (add, rename, archive, icon and colour), optional monthly budgets per category with progress (schema v3, hand-written migration, D20). Budgets repeat monthly with history (D34), categories are archived, never deleted (D35), a Budgets card on the Tracker with a today tick (D36). | ✅ |
| M6 | `m6-backup-export` | Mockup first. Settings › Backup & export: JSON backup and restore (replace everything, with a safety copy and Undo restore), CSV export of entries and transfers (a month or everything), through Android's save and open dialogs (D37–D41). The **v2.0.0 release** (`develop` → `main`) follows M1. | ✅ |
| M7 | `m7-receipt-ocr` | On-device receipt OCR (ML Kit) → prefilled form, `source=ocr` | 💤 |
| M7b | `m7b-assets` | Mockup first. Assets held in units, valued in rupiah: **value = quantity × price per unit**. Examples: a USD deposito (1.000 USD; interest adds USD, the rate moves), digital gold (2 grams; only buying or selling changes it), a Bibit fund (units; the price per unit, NAB, moves), a rupiah deposito (price always 1). The owner updates prices by hand first; a price change moves the value and the total, but is never income, spending or a transaction. To plan then: buying and selling (rupiah out, units in), interest, storing quantities as whole numbers of small units (never `double`, D3), automatic prices later (needs network, D2). Changes two non-goals in [product.md](product.md). | 💤 |
| M8 | `m8-ai-entry` | Type a sentence, get an entry: "Fried chicken for dinner 15000 cash" → an expense of Rp 15.000 from Cash, in a food category, dated today. Uses Gemini (an API key with paid tokens, or through MCP). To plan then: whether it opens a prefilled form or saves directly, a `source` value for it (stored by name, D5, so no migration) with the sentence kept in `rawPayload`, and the network call and sending the text to Google (D2, product.md constraints). | 💤 |
| M9 | `m9-notification-capture` | Bank/e-wallet notification listener, a parser per app, review queue, `/security-review` | 💤 |

## Open decisions

- **Package ID:** see D13 in [decisions.md](decisions.md). Decide in M1.
- **App language:** English for now. Indonesian localisation can come later.
