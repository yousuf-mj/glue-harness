Glue build hand-over handover: approve and build spec 025
Delete when: spec 025 lands on main as done and in Glue

# Glue build hand-over handover · 2026-12-10

First prompt for the new session, ready to type:

> Glue build hand-over handover: approve and build spec 025

## Summary
`open-pr` (specs 023 and 024, glue-core 0.4.3) names the branch, opens the PR, reviews it with a fresh-context reviewer, and merges it only when it is small and clean. PR #74 (glue-core 0.4.4) made `build-from-spec` open its PR with `open-pr`. Its four review rounds kept finding gaps in that hand-over, so the owner merged it as it stood and asked for one spec to settle the rest.

Spec 025 is that spec. It is on main as a **draft**: the owner hasn't approved it yet.

## Where everything is
- **Spec 025 (draft):** `specs/build-handover/025-build-handover.md`, with the index `specs/build-handover/README.md`
- **Glue ticket:** `glue-025-build-handover` (epic `build-handover`, state `todo`)
- **Open findings it settles:** PR #74's description, under "Review notes", the last block
- **Skills involved:** `core/skills/build-from-spec/SKILL.md` §5, `core/skills/roadmap/SKILL.md` "Status", `core/skills/open-pr/SKILL.md`

## Decisions already made (owner, 10 Dec 2026)
- Commit everything the build changed (spec, index, review log, evidence) before calling `open-pr`
- `build-from-spec` sets only the tracker row's Status. `roadmap`'s status reconcile fills PR and actual time from merged PRs. The tracker rows live in Notion, not in git
- Auto-merge rules (spec 024): small is at most 100 lines in 5 files (`docs/` at any size, never the Project list); clean means no blocker or major; one re-review; any repo in the profile

## Steps for the new session
1. Show the owner spec 025's scope, out of scope and ACs, and ask for approval (`quick-spec` step 4)
2. On yes: land it as approved through a `docs/spec-25-ready` PR, and set the Glue ticket's `readyFor` to `build`
3. Run `build-from-spec` on the spec, on the branch `feat/025-build-handover`
4. Open the PR with `open-pr`. Expect "too big" (6+ files): it waits for the owner
5. Delete this handover in the build's PR (`add-to-glue` §6)

## Loose ends (not in spec 025)
- GitHub refused to delete these branches from the cloud session (403), so the owner deletes them: `claude/zen-cannon-y5zxr1`, `docs/spec-23-ready`
- Spec 023 has no "Design impact" line, which `owl`'s hand-off check expects
- `scripts/test_core-rename.sh` fails one test (the `.harness/` move-fails case), on main too. It's likely because cloud containers run as root
- No `open-pr` merge has happened on its own yet. The first small, clean PR will prove the merge path
