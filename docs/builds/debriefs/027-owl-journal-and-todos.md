# Debrief 027: Owl journal lines and top 3 to-dos

- **Outcome:** done. PR 80 (https://github.com/yousuf-mj/glue-harness/pull/80)
- **Time:** estimate 60 min. Cloud builder: first commit 13:31, PR open 13:36 UTC on 10 Dec. Merge needed only a CHANGELOG resolution
- **Spec quality:** written unattended, pre-approved. 4 gaps: no `## Unreleased` on main, outcome-less close, subject cut rule, index status timing. The `.json` vs `.md` Owl record mismatch was flagged in the spec before build
- **What the agents did:** one review round, 4 minors fixed (2 reproduced crashes in `--free`). Its AC-27.9 "core/hooks untouched" test broke the 028 branch; removed at merge
- **Usefulness:** 4. Useful daily feature; the fixed 30-minute slot is a guess to revisit after real use
- **Improvement candidates:**
  - `[build-from-spec] scope guards belong in the PR check, never in a permanent test`
  - `[orchestrate-build] create one CHANGELOG ## Unreleased on main before a parallel wave`
