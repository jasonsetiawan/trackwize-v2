---
name: propose-commit
description: Propose a commit for Jason to review. Runs checks, stages a logical unit of work, shows the diff summary and a Conventional Commit message, then waits for approval before committing. Use whenever a chunk of work is ready to commit on a Trackwize branch.
---

# Propose a commit (Jason reviews every message)

1. **Check the branch.** Refuse if the current branch is `main` or `develop`. Work only happens on `milestone/*` branches.
2. **Run the checks:**
   ```sh
   dart format .
   flutter analyze
   flutter test
   ```
   If any fail, fix them first. Don't propose a commit with failing checks unless Jason explicitly asks for a WIP commit.
3. **Group the changes.** One commit is one logical change. If the work mixes concerns (for example a refactor plus a feature), propose several commits in order.
4. **Show Jason, for each proposed commit:**
   - the files included (`git diff --stat` for the staged paths)
   - the proposed message, in a fenced block:
     ```
     <type>(<optional scope>): <imperative subject, ≤ 72 chars>

     <body: what changed and WHY, wrapped at 72 columns>

     Co-Authored-By: Claude <noreply@anthropic.com>
     ```
     Use the Co-Authored-By trailer that the current session's attribution instructions specify.
   - Types: `feat`, `fix`, `test`, `refactor`, `docs`, `chore`, `ci`, `build`, `perf`, `style`.
5. **STOP.** End the turn and wait. Do not commit until Jason replies with approval ("ok", "approved", "lgtm") or an edited message. If he edits it, use his text exactly.
6. **Commit.** After approval, stage exactly those files (`git add <paths>`, never `git add -A` blindly). Commit with the approved message through a heredoc or `-F` file, so multi-line formatting survives.
7. **Report.** Show `git log --oneline -n 3`. Don't push here; pushing is the `open-pr` skill's job.

Never amend, squash or rebase commits Jason already approved.
