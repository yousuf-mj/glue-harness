# Decision log: make-verify (a verify skill for each repo)

## Standing rules
- UK spelling (from `~/glue/standing-rules.md`, applied 2026-12-09)
- Differences between work and personal setups go in the profile skills (`## Git`, `## Verify`), not in each skill that needs them (from plan, 2026-12-09)
- Glue's own repo and updates are on GitHub on every profile; the profile's other code repos use the profile's `code.git` (from plan, 2026-12-09)

## Entries

### 2026-12-09 · plan (design doc) · approved
Session: Claude Code session on glue-harness, 2026-12-09
Decisions:
- Design `docs/designs/make-verify.md` is approved (merged in #54): you
- Work profile verifies at the laptop with local evidence; personal profile keeps the laptop-plus-cloud path with evidence commits: set per profile in `## Verify` (`where`, `evidence`) (by you)
- Git host is a profile setting, cross-checked against `origin`; `origin` wins on a mismatch. Work is GitLab, personal is GitHub, Glue's own repo is GitHub (by you)
- On GitLab, make-verify commits and pushes after a yes, but leaves the merge request to the user (agent recommendation accepted)
- Round 3 review: shared findings fixed; cloud-only findings deferred to slice 0 (by you)
- Verify skills live in their own repo (ADR 0003), v1 covers web UI and service/API, GitHub cloud path squash-merged (decided 2026-12-07, by you)
Corrections:
- Agent proposed: a phone-first design with GitHub only, for every profile. You changed it to: a per-profile setting, laptop and local for work. Why: "work laptop I never use my phone, only laptop; personal is mainly phone, but it doesn't hurt if things run in the cloud". Type: rule
- Agent proposed: a single yes/no "phone-friendly" or run-time detection as alternatives to a profile block. You chose: a `verify:` block in each profile, "useful as we make different customisations per profile". Type: rule
- Agent proposed: GitLab repos out of scope. You changed it to: a `git:` setting where work is GitLab and personal is GitHub. Why: work repos are on GitLab, and Glue updates stay on GitHub. Type: rule
Wording: none yet (make-verify's user-facing text still needs `docs/designs/make-verify-wording.md`)
Still open:
- Wording table for make-verify's chat messages, Noticed lines and PR text (blocks approval of the specs)
- Slice 0, the cloud spike (personal profile only; blocks the cloud path, not the laptop path)
- Whether a later version should open GitLab merge requests itself

### 2026-12-09 · write-spec · approved
Session: Claude Code session on glue-harness, 2026-12-09
Decisions:
- Specs 019, 020 and 021 are approved and ready for build-from-spec, in that order (by you)
- Laptop path first; the personal cloud path is spec 022, not written until the cloud spike has run (by you)
- Verify lock goes stale by timestamp, with no PID (by you)
- Other hosts get the non-GitHub behaviour; build-from-spec detail lives in a reference file; `save-exchange.sh` takes structured arguments (by you)
- Approved after review rounds 1 and 2; the round 2 fixes were not re-reviewed (by you, chose approval over a third round)
Corrections: none in this stage
Wording: rows 1-32 chosen by tier rules (docs/designs/make-verify-wording.md)
Still open:
- Spec 022 and slice 0, the cloud spike (personal profile only)
- Whether a later version should open GitLab merge requests itself
- Estimate to build: 019 4 h, 020 2 h, 021 4 h (estimates)
