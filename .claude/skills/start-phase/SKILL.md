---
name: start-phase
description: Start a new Trackwize phase or milestone. Syncs develop, creates the milestone/m<N>-<slug> branch, writes the task checklist to docs/milestones, and asks for a UI mockup review when screens change. Use when Jason says "start M3", "new phase: report chart", or similar.
---

# Start a phase

1. **Find the phase.** Read `docs/roadmap.md`, `docs/product.md` and `docs/decisions.md`. Work out the milestone number N and a short kebab-case slug, for example `m4a-report-chart`. If the request is ambiguous, or conflicts with a non-goal or a decision, ask.
2. **Make sure the tree is clean.** Run `git status --porcelain`. If there are uncommitted changes, stop and tell Jason. Never stash or discard his work.
3. **Sync develop:**
   ```sh
   git switch develop
   git pull --ff-only origin develop
   git fetch --prune
   ```
4. **Create the branch:** `git switch -c milestone/<slug>`
5. **Write the checklist.** Create `docs/milestones/<slug>.md` with:
   - goal
   - scope (in and out)
   - a task checklist (`- [ ]`)
   - test plan
   - the Flutter concepts this phase will introduce
6. **UI gate.** If the phase adds or changes screens, make a quick mockup of each affected screen first, following the "UI/UX process" section of CLAUDE.md. Stop for Jason's feedback before writing UI code.
7. **Update the roadmap.** In `docs/roadmap.md`, mark the phase 🚧 and set the **Current phase** line. This is the branch's first commit, through `propose-commit`, together with the checklist file.
8. **Tell Jason** the branch name and show the checklist. Then start implementing, unless he asked you to wait.

Implementation keeps CLAUDE.md's definition of done and teaching rule. Commit through the `propose-commit` skill, never directly.
