# Review log: make-verify specs 019 to 021 (doc mode)

Specs: [specs/make-verify/](../../specs/make-verify/README.md). Design: [docs/designs/make-verify.md](../designs/make-verify.md).

## Rounds
| Round | Reviewers | Raw findings | Distinct | Outcome |
|---|---|---|---|---|
| 1 | Comprehension, Critic, Readiness | 11 majors + 3 nits; 2 blockers + 7 majors + 3 nits; 6 blockers + 8 majors + 3 nits | about 25 after merging duplicates | FIX 21, ASK 2 (lock design; three unconfirmed recommendations), CONTEST 2, MISREAD 0. All FIX items and both ASKs applied |

Counts are approximate: the three reports overlap heavily (the `--match` path, exit codes and lock PID were each raised by all three).

## Finding most worth having
The lock stored a PID, but every agent shell call is a separate short-lived process, so each lock would have looked stale and two builds could have started the same app. Raised by all three reviewers (Comprehension 1, Critic 2, Readiness 3).

## Decisions from triage
- Lock: timestamp staleness with an atomic `mv` break, no PID (you chose this over serialising in orchestrate-build, or a keep-alive process).
- Confirmed by you: other hosts get the non-GitHub behaviour; build-from-spec detail in a reference file; `save-exchange.sh` with structured arguments.
- Decided for you: `disable-model-invocation` dropped (unproven on claude.ai, and an unknown key could break the plugin upload); lock logic moved into a testable script; origin parsing moved into `parse-origin.py`; wording texts held in one file with a test; extra wording rows #19 to #30; "No verify skill" Noticed lines don't count toward the Glue Note.

## CONTEST
- Critic: use `gh pr create` at the laptop. Kept REST, as the design decided one path everywhere (round 2).
- Critic nit: print #18 once per repo or not at all. Kept once per run, in the final report.

## Round 2
Re-run the Critic and Readiness reviewers (the two that raised blockers) after these fixes. Result below.
