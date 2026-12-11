# Debrief 029: diagnose skill

- **Outcome:** done. PR 79 (https://github.com/yousuf-mj/glue-harness/pull/79)
- **Time:** estimate 45 min. Cloud builder: first commit 13:28, PR open 13:35 UTC on 10 Dec. Merge needed CHANGELOG and review-log resolutions
- **Spec quality:** written unattended, pre-approved. Step order was wrong (hand-off to open-pr before clean-up, so debug logs could merge); the builder fixed it. Moving review-code's bug mode out is a decision the owner hasn't seen yet
- **What the agents did:** one review round; 2 majors fixed (a self-matching grep, the step order). Credits Pocock's `diagnosing-bugs` (MIT). Its AC-29.7 protected-paths test removed at merge
- **Usefulness:** 4. Good process skill; nothing calls it until build-from-spec points to it (follow-up)
- **Improvement candidates:**
  - `[quick-spec] when a spec moves behaviour between skills, show the owner that decision before build, even when pre-approved`
  - `[build-from-spec] scope guards belong in the PR check, never in a permanent test`
