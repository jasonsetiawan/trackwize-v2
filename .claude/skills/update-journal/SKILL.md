---
name: update-journal
description: Add a dated entry at the top of docs/journal.md summarising where the project stands. Run only when Jason asks.
disable-model-invocation: true
---

# Update the project journal

Only Jason triggers this. Never update `docs/journal.md` on your own initiative.

1. **Gather the facts:**
   - the current branch
   - `git log --oneline` since the date of the previous entry
   - `gh pr list --state all --limit 10`
   - the current phase in `docs/roadmap.md`
   - any new rows in `docs/decisions.md`
   - anything decided in this conversation
2. **Write a new entry at the top**, below the header and above the previous entry, in the same shape as existing entries:
   ```
   ## YYYY-MM-DD: <short title>

   **Where we are:** <phase, branch, PR state, in 1–3 sentences>

   **Done:** <bullets>

   **Decisions:** <new decisions, with D-numbers if added to decisions.md, or "none">

   **Next steps:** <numbered, concrete>

   **Open questions:** <bullets, or "none">
   ```
   Keep it factual and short, for a future session with no other context. Don't rewrite or delete older entries, except to correct a factual error Jason points out.
3. **Show the entry to Jason.**
4. **Commit.** Commit it through `propose-commit`:
   - If you're on a `milestone/*` branch, commit it there.
   - If you're on `develop`, leave the change uncommitted and say it will go into the next phase's first commit. Never commit to `develop`.
