---
name: "open-pr"
description: "Name the branch from the request (feat/short-summary, fix/…, docs/…), push it and open the pull request to main, so the owner only has to merge. Use on 'open a PR', 'make a PR', 'raise a PR', 'create a branch', or when work is ready for review."
---

# Open PR

Turn "open a PR" into a well-named branch and an open pull request to `main`. The request is the yes: don't ask again before pushing or opening. The owner always merges.

## 1. Name the branch
`<prefix>/<summary>`, at most 50 characters in all.

| Prefix | Use for |
|---|---|
| `feat/` | New or changed behaviour, skill changes included |
| `fix/` | A bug fix |
| `hotfix/` | An urgent fix to something broken on `main` |
| `docs/` | Docs and specs only |
| `chore/` | Versions, scripts and upkeep |

- The summary is 2 to 5 lowercase words joined by hyphens, taken from the request. Use only `a-z`, `0-9` and `-`.
- When the work comes from a spec, start the summary with its 3-digit number: `feat/022-glue-on-notion`. Otherwise: `feat/ui-design-standards`.
- When a change fits two prefixes, use the first that fits in the table's order.

## 2. Get the branch ready
1. **Uncommitted changes:** if `git status` shows any, list them and ask whether to commit them into this PR. Push nothing until answered.
2. **Wrong name:** if the current branch doesn't match step 1 (for example `claude/zen-cannon-y5zxr1`, or `main`), create the named branch at the current commit: `git checkout -b <name>`. Leave the old branch in place and name it in the reply. Never push to `main`.
3. **Right name:** a branch that already matches step 1 is kept as it is.
4. Push: `git push -u origin <name>`. If the push is refused, retry once. If it's refused again, reply `Push refused: <error>` and stop. Open no PR.

## 3. Open the PR
- **Already open:** if the branch has an open PR, the push has updated it. Reply with that PR's link and open no second one.
- Open the PR to `main`, not as a draft. Use `gh pr create`, or `gh api repos/<owner>/<repo>/pulls` where only the REST API works.
- **Title:** `Spec <NN>: <title>` when the work comes from a spec, otherwise a one-line summary of the change.
- **Body:** the repo's PR template headings if it has one. Otherwise:
  - `Summary`: what changed and why, in a few lines
  - `Checks`: what ran and the result, failures included
  - `Open for you`: decisions or checks left for the owner, or `None`
- Add `glue:<id>` when the work has a Glue ticket (a `Glue ticket:` line on its spec), and the session's attribution lines.
- Never merge, approve or close the PR.

## 4. Reply
Three lines: the branch (and the old branch left in place, if renamed), the PR link, and one action: merge it when you're happy.

## Tell Glue (last step, every time)
When the PR opens, run `add-to-glue` with a **PR opened** event, before the final reply. Don't ask first and don't skip it. If Glue can't be reached, say so in one line and carry on.
