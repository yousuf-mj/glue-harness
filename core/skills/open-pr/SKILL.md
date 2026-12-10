---
name: "open-pr"
description: "Name the branch from the request (feat/short-summary, fix/…, docs/…), push it, open the pull request to main, review it with a fresh-context reviewer and merge it when it is small and clean. Use on 'open a PR', 'make a PR', 'raise a PR', 'create a branch', or when work is ready for review."
---

# Open PR

Turn "open a PR" into a well-named branch and an open pull request to `main`, then review it. The request is the yes: don't ask again before pushing or opening. Small PRs with a clean review are merged here; everything else waits for the owner.

## 1. Name the branch
`<prefix>/<summary>`, at most 50 characters in all.

| Prefix | Use for |
|---|---|
| `hotfix/` | An urgent fix to something broken on `main` |
| `fix/` | A bug fix |
| `docs/` | Docs and specs only |
| `chore/` | Versions, scripts and upkeep |
| `feat/` | Any other new or changed behaviour, skill changes included |

- The summary is 2 to 5 lowercase words joined by hyphens, taken from the request. Use only `a-z`, `0-9` and `-`.
- When the work comes from a spec, start the summary with its 3-digit number, as in the spec's file name (`023`, never `23`): `feat/022-glue-on-notion`. Otherwise: `feat/ui-design-standards`.
- Use the first row that fits, top to bottom. `feat/` is the fallback.

## 2. Get the branch ready
1. **Open PR first:** if the current branch already has an open PR (`gh pr list --head <branch>`, or `gh api "repos/<owner>/<repo>/pulls?head=<owner>:<branch>&state=open"`), keep the branch whatever its name, push to it and go to step 3.
2. **Uncommitted changes:** if `git status` shows any, list them and ask whether to commit them into this PR. Push nothing until answered.
3. **Wrong name:** if the current branch doesn't match step 1 (for example `claude/zen-cannon-y5zxr1`, or `main`), create the named branch at the current commit: `git checkout -b <name>`. Leave the old branch in place and name it in the reply. Never push to `main`.
4. **Right name:** a branch that already matches step 1 is kept as it is.
5. Push: `git push -u origin <name>`. If the push is refused, retry once. If it's refused again, reply `Push refused: <error>` and stop. Open no PR.

## 3. Open the PR
- **Already open:** if the branch has an open PR, the push has updated it. Open no second one, and go on to step 4 with that PR.
- Open the PR to `main`, not as a draft. Use `gh pr create`, or `gh api repos/<owner>/<repo>/pulls` where only the REST API works.
- **Title:** `Spec <NN>: <title>` when the work comes from a spec, otherwise a one-line summary of the change.
- **Body:** the repo's PR template headings if it has one. Otherwise:
  - `Summary`: what changed and why, in a few lines
  - `Checks`: what ran and the result, failures included
  - `Open for you`: decisions or checks left for the owner, or `None`
- Add `glue:<id>` when the work has a Glue ticket (a `Glue ticket:` line on its spec), and the session's attribution lines.
- Merge only through the gate in step 4. Never approve or close a PR.

## 4. Review and merge
1. **Review:** run `review-code` with one fresh-context reviewer on the PR's diff against `main`: against the spec when the work comes from one, otherwise against the PR's `Summary`. Run it unattended, as `build-from-spec` §4 does for feature specs: triage the findings yourself, without the user; skip its review log, so the PR doesn't change. A finding marked ASK, a security blocker, or a blocker or major you would CONTEST means no merge: the PR waits for the owner.
2. **Clean** means the review has no blocker and no major. Put any nits in the PR body under `Review notes`.
3. **Findings:** fix each valid blocker and major, push, and run one more fresh review. If that is clean and the PR is still small, go on to the gate. Otherwise don't merge: put the findings in the PR body under `Review notes`.
4. **Small** means at most 100 changed lines (added plus removed, from the PR's own counts) in at most 5 files. A `docs/` PR is small at any size: one where every changed file is under `docs/` or `specs/`, whatever the branch is called. A PR that touches anything on `quick-spec`'s Project list (payments, auth or permissions, personal data, hard-to-reverse migrations, public contracts) is never small.
5. **Gate.** Merge, with a merge commit pinned to the checked commit (`gh pr merge --merge --match-head-commit <sha>`, or `sha=<sha>` on the REST merge call), only when all of these are true:
   - the PR is small and the review is clean
   - the repo is in the profile's `repos:`
   - the repo's local checks passed on the PR's head commit: run them after the last push, as `build-from-spec` §3 names them (the changed-tests check if the repo has one, otherwise the full test suite, plus type check and lint)
   - GitHub reports the PR mergeable with no conflicts
6. **Record:** before merging, add one PR comment with the session's attribution lines: `Merged by open-pr: review clean (<n> nits), <lines> lines in <files> files, checks passed at <sha>.`

## 5. Reply
- **Merged:** the branch (and the old branch left in place, if renamed), the PR link, and `Merged: review clean, <lines> lines in <files> files`.
- **Not merged:** the branch, the PR link, and the first gate that failed, in this order: `too big: <lines> lines in <files> files`, `review found <n> blockers or majors`, `repo not in the profile`, `checks failed`, `conflicts with main`. Then one action: review and merge it.

## Tell Glue (before the reply, every time)
After step 3, whether the PR is new or was already open, run `add-to-glue` with a **PR opened** event (its event key stops a repeat). After a merge in step 4, also send a **PR merged** event. Then reply. Don't ask first and don't skip it. If Glue can't be reached, say so in one line and carry on.
