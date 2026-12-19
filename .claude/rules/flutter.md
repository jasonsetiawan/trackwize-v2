---
paths:
  - "lib/**"
  - "test/**"
---

# Flutter/Dart conventions for Trackwize

## Teaching rule

Jason is learning Flutter and is fluent in Python, Rust and C++. Add short `// Flutter:` comments on non-obvious patterns, the first time they appear in a file:
- StatelessWidget vs StatefulWidget, and ConsumerWidget vs ConsumerStatefulWidget
- `BuildContext`, keys and `const` constructors
- `setState`, `initState`/`dispose`, and checking `mounted` after `await`
- Riverpod provider types, `ref.watch` vs `ref.read`
- Drift queries and streams, `Future`/`Stream`/`async`

Use analogies to Rust, C++ or Python where they help. Don't comment the obvious. See `lib/app.dart` for the tone.

## Architecture

- **Feature-first folders:**
  - `lib/core/` (db, theme, formatting, router)
  - `lib/features/<feature>/` with `data/` (DB, repositories), `domain/` (models, pure logic) and `presentation/` (screens, widgets, providers)
  - `test/` mirrors `lib/`
- **Libraries.** Add each one only in the milestone that needs it:
  - State: `flutter_riverpod`, with hand-written providers and no Riverpod codegen (D6)
  - DB: `drift` (D7), with in-memory DBs in tests
  - Navigation: `go_router`
  - Charts: `fl_chart`
  - Formatting: `intl`
- Business logic (aggregations, parsing, formatting) is plain Dart outside widgets, so it can be unit-tested.
- Use package imports only (`package:trackwize/...`). This is enforced by lint.
- No network access for app features (D2).

## Money and data

- **Money is always `int` rupiah, never `double`** (D3). Format it with the shared helper in `lib/core/formatting/`, which uses `NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0)`.
- Transactions have `source` (`manual | ocr | notification`) and a nullable `rawPayload` (D5).

## UI

- Implement only designs Jason has approved (mockup first; see `docs/workflow.md`).
- Colours, typography and spacing come from `lib/core/theme/`. Use `Theme.of(context).colorScheme` and never hard-code colours.
