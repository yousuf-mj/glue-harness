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

## Round 2 (Critic and Readiness re-run; the last round under the loop limit)
| Reviewer | Findings | Outcome |
|---|---|---|
| Critic | 1 blocker, 5 majors, 3 nits | All fixed except one nit contested |
| Readiness | 3 blockers, 11 majors, 3 nits | All fixed |

Blockers found and fixed:
- Stale-lock break was not atomic: two builders could both take a stale lock. Now serialised under a second `mkdir` mutex, with a unique rename and a 20-repetition race test (Critic 1).
- `origin` was read ambiguously, so the `insteadOf` dry runs could not pass: now `git config --get remote.origin.url` (Readiness 1).
- Wording row #6 carried a build note that would be printed: now a plain `<supported surfaces>` placeholder (Readiness 2).
- The pstack LICENSE and feature-map example had no source or content: now specified (Readiness 3).

Other fixes: lock rounds clamped to `min(60, remaining)`, re-entrant `take`, `touch` checks the owner, `break` command; fixture 903 redesigned so its trap is deterministic; the fixture verify skill, its features and `--skip-glob-check` specified; default-branch fallback order; one ordered list of failure causes; SKILL.md always runs the finder first; a Glue Note needs 1 or more counted items; extra tests for every wording row and AC; wording rows #31 and #32 added.

CONTEST: Critic nit, select regression features by a `Files:` globs line in each feature file instead of whole-word ids. This is a design change, not a spec fix; left as is. Critic note: a number redacted to a string keeps the JSON valid (applied); an env value equal to a feature id rewriting `summary.md` is accepted as unlikely.

Result: no known blockers. Round 2 was the last round under the loop limit, so the fixes were not re-reviewed. A third round needs your yes.
