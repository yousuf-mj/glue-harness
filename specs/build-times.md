# Build times

Measured build times for this repo's specs. `quick-spec` estimates a new spec from the closest rows here, and `build-from-spec` adds a row when it marks a spec done.

Actual is agent time from the first to the last build commit, from commit times. It is a lower bound: reading before the first commit, writing the PR and waiting for merge aren't counted. "Real run" means the build had to run something outside the repo's test scripts (a browser, a running service, the laptop).

| Spec | What | ACs | PR size | Real run | Estimate | Actual | PR |
|---|---|---|---|---|---|---|---|
| 019 | make-verify for web UI apps | 18 | 27 files, +1315 | yes | 4 h | 15 min | #71 |
| 020 | make-verify for services and APIs | 9 | 25 files, +609 | yes | 2 h | 11 min | #77 |
| 021 | build-from-spec uses a verify skill | 14 | 26 files, +1043 | yes | 4 h | 50 min | #83 |
| 022 | Glue notes live in Notion | 10 | 21 files, +111 | no | 60 min | 7 min | #65 |
| 023 | open-pr names the branch and opens the PR | 9 | 9 files, +99 | no | 45 min | 4 min | #69 |
| 024 | open-pr reviews and merges small PRs | 9 | 7 files, +60 | no | 45 min | 3 min | #72 |
| 025 | build-from-spec hands over to open-pr | 6 | 9 files, +18 | no | 30 min | 3 min | #76 |
| 026 | loose ends from 019 and 020 | 7 | 11 files, +184 | no | 1.5 h | 4 min | #81 |
| 027 | Owl journal lines and top 3 to-dos | 9 | 9 files, +322 | no | 60 min | 4 min | #80 |
| 028 | glue status in one call | 9 | 19 files, +447 | no | 60 min | 3 min | #82 |
| 029 | diagnose skill | 8 | 16 files, +577 | no | 45 min | 3 min | #79 |
| 030 | one naming rule for hand-offs | 8 | 10 files, +110 | no | 45 min | 5 min | #98 |
| 031 | board page on the laptop | 8 | 18 files, +460 (with 032) | yes | 60 min | 7 min | #100 |
| 032 | Now strip on the Glue board | 7 | 18 files, +460 (with 031) | yes | 60 min | 10 min (to publish) | #100 |
