# Debrief 021: build-from-spec uses a repo's verify skill

- **Outcome:** done. PR 83 (https://github.com/yousuf-mj/glue-harness/pull/83), glue-core 0.4.8
- **Time:** estimate 4 h. Builder commits 13:19–13:50 UTC on 10 Dec (30 min); PR open to merge waited overnight for the owner. One builder round, no continuations
- **Spec quality:** 3 corrections within scope (scenario 2 quote, retry after relaunch, redaction fails closed). T4's redaction case couldn't happen as written (the redactor never reads file names)
- **What the agents did:** 16 parallel dry-run builders proved the behavioural ACs cheaply. 3 reviewers + 1 verifier kept 4 of 4 majors, all fixed; the redaction fail-open finding was worth having. Added `drive.js` and a test-only pause hook that weren't asked for
- **Usefulness:** 5. Biggest spec of the run, built clean first time with real proof
- **Improvement candidates:**
  - `[quick-spec] estimates run 4–8x high for skill-text specs: calibrate from measured commit times`
  - `[write-spec] check each manual test case can actually fail before approval`
