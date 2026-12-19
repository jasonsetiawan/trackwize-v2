# Project journal

Where the project stands, newest entry first. **Updated only when Jason asks** (`/update-journal`). A new session should read the top entry first.

---

## 2026-12-19: Session 1, planning and M0 bootstrap

**Where we are:** M0 (bootstrap) is built locally and verified:
- `flutter analyze` is clean and the tests pass.
- The app launches on the Pixel.

**Nothing is committed or pushed yet.** The commit messages are waiting for Jason's approval.

**Done this session:**
- Planned the app and the agentic workflow. Decisions D1–D13 are in `docs/decisions.md`.
- Dev environment ready:
  - `gh` installed and logged in as `jasonsetiawan`
  - Android licenses accepted
  - `C:\Android\platform-tools` added to PATH
  - Pixel 9 Pro connected over adb
- Created the private GitHub repo `jasonsetiawan/trackwize-v2`, with auto-delete of merged branches on. Local git is initialised with the `origin` remote. No commits yet.
- Scaffolded the Flutter Android app (placeholder package `com.jasonsetiawan.trackwize`).
- App shell: `TrackwizeApp`, `AppTheme`, `HomeScreen` and a widget test.
- Claude Code setup:
  - CLAUDE.md
  - `.claude/rules/flutter.md`
  - skills: `start-phase`, `propose-commit`, `open-pr`, `after-merge`, `update-journal`
  - the `dart format` hook, pipe-tested and working
  - `.mcp.json` with the Dart MCP server
- CI workflow, Dependabot, PR template.
- Big-picture docs: product, roadmap, decisions, workflow, this journal, CHANGELOG.
- Slimmed CLAUDE.md: details moved to `docs/workflow.md`, Flutter conventions to `.claude/rules/flutter.md` (loaded only for `lib/` and `test/`), steps kept in the skills.

**Agreed workflow:** phase → branch → code → Jason reviews the commit message → push → PR → Jason merges → prune merged branches.

**Next steps, in order:**
1. Jason approves the commit messages.
2. Commit `README.md` to `main` (bootstrap: the only direct push to `main`). Create and push `develop`, and set it as the GitHub default branch.
3. Write `.claude/settings.json` (permissions and the hook). It's written only after step 2, so its deny rules don't block the bootstrap pushes.
4. Create `milestone/m0-bootstrap` and make 4 commits:
   - scaffold
   - Claude setup
   - CI
   - docs
5. Open PR #1 into `develop` and get CI green. Jason merges. Run `after-merge`.
6. Then M1 (release pipeline). Before that, Jason creates the signing keystore, and decides the final package ID (D13).

**Open questions:**
- Final package ID (D13), due in M1.
- App language: English for now. Indonesian localisation later?
