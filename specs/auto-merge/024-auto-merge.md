# 024: open-pr reviews every PR and merges small, clean ones

Glue ticket: glue-024-auto-merge
Status: done
Approved: 2026-12-10 (owner, in chat)
Route: feature
Depends on: 023 (open-pr, PR #69)
Estimate: 45 minutes of agent time from approval to merged PR (estimate)
Measured: 3 min, first to last build commit · 9 ACs · real run no · PR #72

## Scope
After `open-pr` opens a PR, a fresh-context reviewer checks it. If the review finds no blocker or major, the PR is small, and the checks pass, `open-pr` merges it and leaves a record on the PR. Anything else waits for the owner, with the reason.

## Why
On 9 Dec 2026 the owner asked that PRs be reviewed automatically with no context and merged when nothing comes back, especially small ones, so they don't have to merge every change by hand. The same day, one fresh review of PR #69 found four real problems, so the review stays in front of every merge.

## Decisions (owner, 9 Dec 2026)
- Small: at most 100 changed lines in at most 5 files; a `docs/` PR counts as small at any size; nothing on `quick-spec`'s Project list is ever small
- Clean: no blocker or major; nits are allowed and listed
- Findings: fix the valid ones, one fresh re-review; merge only if that is clean and the PR is still small
- Repos: any repo in the profile's `repos:`; any other repo waits for the owner

## Out of scope
- Approving PRs, or closing them
- Waiting on hosted CI (the gate uses local checks, as `build-from-spec` does)
- Deleting branches after the merge
- A second model as reviewer
- Changing `build-from-spec` or `orchestrate-build` merge rules

## Design
None (no UI).

## Acceptance criteria
- AC-24.1 After the PR opens (or an open PR is updated), `open-pr` runs `review-code` with one fresh-context reviewer on the PR's diff against `main`: against the spec when the work comes from one, otherwise against the PR's `Summary`.
- AC-24.2 Small: at most 100 changed lines (added plus removed, from the PR's own counts) in at most 5 files. A `docs/` PR (every changed file under `docs/` or `specs/`) is small at any size. A PR that touches anything on `quick-spec`'s Project list (payments, auth or permissions, personal data, hard-to-reverse migrations, public contracts) is never small.
- AC-24.3 Clean: the review has no blocker and no major. Nits go in the PR body under `Review notes`.
- AC-24.4 Findings: `open-pr` fixes each valid blocker and major, pushes, and runs one more fresh review. If that is clean and the PR is still small, it goes to the merge gate. Otherwise it is not merged, and the findings go in the PR body under `Review notes`.
- AC-24.5 Merge gate: `open-pr` merges (merge commit) only when all are true: small (AC-24.2), clean (AC-24.3), the repo is in the profile's `repos:`, the repo's local checks passed on the PR's head commit, and GitHub reports the PR mergeable with no conflicts.
- AC-24.6 Record: before merging, `open-pr` adds one PR comment: `Merged by open-pr: review clean (<n> nits), <lines> lines in <files> files, checks passed at <sha>.`, plus the session's attribution lines.
- AC-24.7 Not merged: the reply gives the PR link and one line naming the first gate that failed (`too big: <lines> lines in <files> files`, `review found <n> blockers or majors`, `repo not in the profile`, `checks failed`, `conflicts with main`), then one action: review and merge it.
- AC-24.8 After a merge, `open-pr` runs `add-to-glue` with a **PR merged** event.
- AC-24.9 `open-pr` no longer says "Never merge": it says it merges only through the gate in AC-24.5 and never approves or closes a PR. `scripts/test_open-pr.sh` T2 changes from checking "Never merge" to checking the gate (a named test change).

## Tests
- `scripts/test_open-pr.sh` T4: the skill names the 100-line and 5-file limits, the `docs/` rule and the Project-list exclusion (AC-24.2); "no blocker and no major" (AC-24.3); one re-review (AC-24.4); each gate condition (AC-24.5); the comment text (AC-24.6); each not-merged reason (AC-24.7)
- `scripts/test_open-pr.sh` T2, changed: "never approves or closes" and the gate wording replace "Never merge" (AC-24.9)
- Real run: the build's own PR goes through `open-pr`. It touches more than 5 files, so it proves the not-merged path (AC-24.1, AC-24.7). The merge path is proved on the next small PR, and the result is added to this spec's Findings.

## Contracts
None.

## Files likely to change
- `core/skills/open-pr/SKILL.md`
- `scripts/test_open-pr.sh`
- `core/.claude-plugin/plugin.json` (next patch version), `CHANGELOG.md`

## Docs and guides to update
- `docs/skill-status.md`, the open-pr row: `New: names the branch <prefix>/<summary>, opens the PR, reviews it and merges small clean ones (specs 023, 024)`
- `README.md`: None (core skills aren't listed)
