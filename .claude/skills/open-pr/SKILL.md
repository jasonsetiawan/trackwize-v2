---
name: open-pr
description: Push the current milestone branch and open a pull request into develop using the repo PR template, then watch CI until it passes, fixing failures through propose-commit. Use when Jason says the phase is ready for review, or after the last approved commit of a phase.
---

# Open a PR into develop

1. **Pre-flight:**
   - Current branch matches `milestone/*`.
   - The phase's `docs/milestones/<slug>.md` checklist is ticked.
   - The last commit sets the phase's row in `docs/roadmap.md` to ✅. If any items were left out, it says so in the milestone file.
   - `git status --porcelain` is empty. Commit leftovers through `propose-commit` first.
   - `flutter analyze` and `flutter test` pass.
2. **Push:** `git push -u origin <branch>`. Never force-push.
3. **Create the PR:**
   ```sh
   gh pr create --base develop --head <branch> --title "<type>: <phase summary>" --body-file <tmpfile>
   ```
   Fill the body from `.github/pull_request_template.md`:
   - Summary: what and why
   - Changes, as bullet points
   - Flutter concepts introduced: a short explainer of each new pattern, for learning
   - How to test: commands, plus manual steps on the phone
   - Screenshots, if UI changed (ask Jason to attach them, or note "n/a")
   - Checklist
   - End with the PR attribution line from the session's attribution instructions.
4. **Watch CI:** `gh pr checks <number> --watch`.
   - If CI fails, read the logs (`gh run view <run-id> --log-failed`) and fix the cause. Commit the fix through `propose-commit` (Jason approves the message), push again, and keep watching.
5. **Hand off.** Give Jason the PR URL and a 3-line summary. Remind him that he merges (recommended: "Rebase and merge"), and suggest `/code-review` if he wants a second opinion.

Never run `gh pr merge`.
