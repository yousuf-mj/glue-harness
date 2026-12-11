# Debrief 026: loose ends from 019 and 020

- **Outcome:** done with changes. PR 81 (https://github.com/yousuf-mj/glue-harness/pull/81)
- **Time:** estimate 1.5 h. Cloud builder: first commit 13:32, PR open 13:37 UTC on 10 Dec. Merge needed one manual fix on 11 Dec: main kept the old README make-verify line next to the new one (no conflict marker), and the 026 test caught it
- **Spec quality:** written unattended by Claude, pre-approved. 4 gaps left open (stdout vs stderr, joining several pids, empty pid file case, README test list). The "hooks print twice" item couldn't be reproduced; fixed by making the hook quiet on success
- **What the agents did:** one fresh review round, 2 minors fixed, 3 left in Findings. Its `plugin.json` check against origin/main was a build-time guard that would fail every later release; removed at merge
- **Usefulness:** 4. Real fixes, but the hooks item may only hide the noise
- **Improvement candidates:**
  - `[build-from-spec] scope guards (files untouched vs origin/main) belong in the PR check, never in a permanent test`
  - `[orchestrate-build] after merging main into a branch, rerun every test: silent duplicates slip past conflict markers`
