# 025: build-from-spec hands over to open-pr cleanly

Glue ticket: glue-025-build-handover
Status: done
Route: feature
Depends on: 024 (open-pr review and merge)
Estimate: 30 minutes of agent time from approval to merged PR (estimate)
Measured: 3 min, first to last build commit · 6 ACs · real run no · PR #76

## Scope
`build-from-spec` commits everything the build changed before it calls `open-pr`, so `open-pr` never stops to ask. The tracker row's PR and actual time come from `roadmap`'s status reconcile, not from the builder.

## Why
PR #74 (10 Dec 2026) went through four review rounds, and each found a new gap in the hand-over. The one left open: `review-code` adds a line to the review log, and walk screenshots stay in the tree, but §5 commits only the spec, index and tracker. So `open-pr` finds uncommitted files and asks before pushing. The tracker rows live in Notion (`roadmap`), not in git, so "commit the tracker" and "push the PR number" were wrong steps.

## Decisions (owner, 10 Dec 2026)
- Commit everything the build changed (spec, index, review log, evidence) before `open-pr`
- `build-from-spec` sets only the tracker row's Status; `roadmap`'s status reconcile fills PR and actual time from merged PRs

## Out of scope
- `open-pr`'s own rules
- `orchestrate-build`, which already runs `roadmap` status mode at the end of a run
- Where screenshots are stored

## Design
None (no UI).

## Acceptance criteria
- AC-25.1 `build-from-spec` §5's tracker line sets only the row's Status (and creates the row if missing). It says the PR and actual time are filled by `roadmap`'s status reconcile.
- AC-25.2 `build-from-spec` §5 commits everything the build changed (spec, index, review log, evidence) before calling `open-pr`, so the tree is clean.
- AC-25.3 The §4 review stands in for `open-pr`'s review only if it found no blocker or major and nothing but the spec, index, review log and evidence changed after it.
- AC-25.4 The "After `open-pr` returns" tracker step is gone: no step in `build-from-spec` writes the PR number or actual time.
- AC-25.5 `roadmap`'s Status section: `build-from-spec` sets Status when a spec starts and finishes. The reconcile fills each row's PR and actual time (first commit to merge) from merged PRs, and creates missing rows.
- AC-25.6 `scripts/test_open-pr.sh` T3 checks AC-25.1 to AC-25.4, and that "Commit the spec, index and tracker changes" and "add its number to the tracker row" no longer appear (a named test change).

## Tests
- `scripts/test_open-pr.sh` T3, changed: the new wording for AC-25.1 to AC-25.4 and the two removed phrases (AC-25.6)
- `scripts/test_open-pr.sh` T5: `roadmap` names the reconcile filling PR and actual time (AC-25.5)
- Real run: this build's PR goes through `open-pr` from a clean tree

## Contracts
None.

## Files likely to change
- `core/skills/build-from-spec/SKILL.md`, `core/skills/roadmap/SKILL.md`
- `scripts/test_open-pr.sh`
- `core/.claude-plugin/plugin.json` (next patch version), `CHANGELOG.md`

## Docs and guides to update
None.
