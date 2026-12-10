# Code review log

One line per PR: date, PR, reviewers, FIX / CONTEST / ASK, the finding most worth having.

- 2026-12-01 · spec 010 migration runbook · goldfish code review (Spec, Standards) · FIX 9 / CONTEST 1 / ASK 1 · Restore could wipe edits made between its rounds while check-restore still passed
- 2026-12-03 · spec 013 release day · goldfish code review (1 fresh reviewer) · FIX 2 Required + 4 Optional + 2 Nits / CONTEST 0 / ASK 2 (catch-up old-state rule, rollback versions) · Steps 8 and 9 re-verified the step-3 file without reading the board again, so the after-release checks could never fail
- 2026-12-07 · spec 017 review improvements (PR #46) · review-code (1 fresh reviewer, Spec + Standards) · FIX 4 / CONTEST 0 / ASK 0, 1 major left as a PR note; MISREAD 0 · No lead step for DIRTY CHECKOUT, so a reviewer's test run or an uncommitted round-2 fix would stall every review
- 2026-12-07 · spec 018 build guardrails · review-code (2 fresh reviewers, Standards + Spec; verifier kept 7 of 7) · FIX 6 / CONTEST 1 / ASK 0; MISREAD 0 · A feature-route builder could edit the spec's expected value under §2's no-stop rule and so approve its own cheap green
- 2026-12-09 · spec 022 glue on notion · review-code (1 fresh reviewer, Spec + Standards; 2 mutations rerun) · 0 blockers / 5 majors / 5 nits; fixed 4 majors + 5 nits, 1 major (version pin) asked · Parked ideas went to the board, never the Notion Inbox, so the spec's own manual tests could not pass
- 2026-12-10 · spec 025 build hand-over (feat/025-build-handover, reviewed d79434f) · code mode, 2 reviewers (spec, standards) · spec: 0 blocker, 0 major, 2 nits (1 FIX: roadmap said build-from-spec writes nothing else yet it creates rows; 1 CONTEST: handover deletion is add-to-glue §6) · standards: 0 blocker, 0 major, 2 nits (CONTEST: evidence vs GLOSSARY Evidence commit is out of scope, noticed; CONTEST: T3 single-if style pre-dates this change) · worth having: roadmap/build-from-spec disagreement on who creates rows
