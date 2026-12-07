# Retro: review skills round (2026-12-07)

Mini retro. Covers PRs 42–47: the external skill-pack comparison, the local pre-commit check, specs 016 and 017, and the token-meter keep-warm fix.

## Measured time
- **Comparison and pre-commit hook:** finished by 10:29 (PR 42).
- **Specs 016 and 017:** approved and on main at 12:01 (PR 43).
- **Build 016:** PR 44, opened 13:03, merged 13:09.
- **Build 017:** PR 46, opened 13:20, merged 13:33.
- **Keep-warm fix:** PR 45 opened 13:13, then PR 47 merged at 13:29.
- **Total:** about 3 hours from the first PR to the last merge. No spec had an estimate, so there's nothing to compare against.

## What went well
- **Parallel work.** Three subagents compared the three skill packs at the same time. Both builds ran in side sessions while this session carried on.
- **No rework.** Six PRs merged and none were reverted.
- **The review found real problems.** The 017 review found four fixes, including a gap where an uncommitted change would have stalled every review (`DIRTY CHECKOUT`). The T2 dry run proved findings with commands.

## Gaps and root causes
1. **CI was recommended without checking cost.** The user had to raise the cost themselves. Root cause: the recommendation came before the user's constraints were checked (multiple private projects coming).
2. **A knock-on rename surfaced late.** Choosing `review-*` names meant also renaming `elephant-plan`, but that only came out after the pick. Root cause: the options didn't say what else each one would change.
3. **No time estimate.** Quick-spec had no estimate field, so time against estimate couldn't be shown.
4. **Spec 016 has no line in `code-review-log.md`.** Not fixed this round.
5. **14 stale remote branches.** 11 are merged and 3 are superseded docs branches from 30 Nov. Not cleaned up this round.
6. **A repeated `writing` learning (count 2) wasn't yet promoted.**

## Changes applied (glue-core 0.3.2)
- **quick-spec:** the header gains `Estimate:`.
- **build-from-spec:** the PR report shows the spec's estimate against the actual time from approval to merge, taken from commit times.
- **writing:** "A first draft is layout only" is added to step 1, promoted from learnings.
- **Glue `learnings.md`:** two new lines, one for gap 1 and one for gap 2.

## Open
- **Majors rule:** build-from-spec (feature route) puts remaining majors in PR notes, but orchestrate-build makes builders fix every major. These need aligning in a small follow-up spec.
- **Gaps 4 and 5:** left as they are, by choice.
- **Installed plugin:** run `/update-glue` so it picks up 0.3.x.
