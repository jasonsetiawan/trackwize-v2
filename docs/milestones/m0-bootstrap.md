# M0: Bootstrap

**Goal:** a runnable app shell, plus all the tooling that lets Claude Code work through the branch → commit review → PR → merge loop.

## Scope

- **In:**
  - Flutter scaffold (Android)
  - lints
  - placeholder home screen and test
  - CLAUDE.md
  - Claude Code settings, hook and skills
  - Dart MCP
  - CI
  - Dependabot
  - PR template
  - roadmap
- **Out:** app features, release signing (M1)

## Tasks

- [x] `flutter create` (Android only, package `com.jasonsetiawan.trackwize`, a placeholder)
- [x] Strict analysis options
- [x] App shell (`TrackwizeApp`, `AppTheme`, `HomeScreen`) with `// Flutter:` comments
- [x] Widget test
- [x] CLAUDE.md (session orientation, workflow, definition of done, teaching rule, architecture)
- [x] Big-picture docs: `docs/product.md`, `docs/decisions.md`, `docs/roadmap.md`, `docs/workflow.md`
- [x] `docs/journal.md` (updated only on request via `/update-journal`) and `CHANGELOG.md`
- [x] Lean CLAUDE.md, with Flutter conventions in path-scoped `.claude/rules/flutter.md`
- [x] `.claude/settings.json`: permissions and the `dart format` hook
- [x] Skills: `start-phase`, `propose-commit`, `open-pr`, `after-merge`, `update-journal` (user-only)
- [x] `.mcp.json` with the Dart MCP server
- [x] CI workflow, Dependabot, PR template
- [x] Smoke run on the Pixel 9 Pro

## Test plan

- `flutter analyze` shows 0 issues, and `flutter test` passes, both locally and in CI.
- The app launches on the device and shows the home screen.

## Flutter concepts introduced

- StatelessWidget and pure `build()`
- `const` constructors and `super.key`
- `BuildContext` and `Theme.of`
- `Scaffold`
- Material 3 `ColorScheme.fromSeed`
- widget tests with `pumpWidget` and `find`
