# 029: diagnose skill gets a red command before any hypothesis

Status: done
Approved: 2026-12-10 (owner, in advance, lunch run)
Route: feature
Estimate: 45 minutes of agent time from approval to merged PR (estimate)
Measured: 3 min, first to last build commit · 8 ACs · real run no · PR #79
Depends on: none
Ships in: glue-core, next patch release (version set at release)
Source: inbox idea "standalone diagnose skill (Pocock diagnosing-bugs: red-capable command before any hypothesis)"; [docs/reviews/2026-12-07-external-skill-packs.md](../../docs/reviews/2026-12-07-external-skill-packs.md) shortlist #5; Matt Pocock's [`diagnosing-bugs`](https://github.com/mattpocock/skills/blob/main/skills/engineering/diagnosing-bugs/SKILL.md) (MIT)

## Scope
A new core skill, `diagnose`, for a bug whose cause isn't known. It first gets one command that goes red on the user's exact symptom, and only then forms hypotheses, changes one thing at a time and confirms the same command goes green. review-code's bug mode moves into it, so Glue has one bug process.

## Why
Specs 016 and 017 parked `diagnose`. review-code's bug mode starts from a hypothesis and never asks for a reproduction, which is the failure Pocock's skill exists to prevent: "No red-capable command, no Phase 2."

## Decisions (Claude, 10 Dec 2026, pre-approved by owner)
- **New skill, and bug mode moves out of review-code.** Reason: one bug process, and review-code goes back to reviewing diffs. Knock-on: review-code loses its bug mode section, its "On stubborn bugs" line and "or diagnose a stubborn bug" in its description; `GLOSSARY.md` line 19 and the review-code row in `docs/skill-status.md` change. No skill calls bug mode today (`grep -rn "bug mode" core profiles` finds only review-code), so no other caller changes. The shared review block is untouched.
- **Name: `diagnose`.** Reason: the word specs 016, 017 and the inbox already use, a plain verb like `plan`, and Pocock's own earlier name. Knock-on: new folder `core/skills/diagnose/` only; no rename; `check-names.sh` word list unaffected.
- **Trigger: user-invoked only.** The description triggers on "diagnose", "debug this", "why is this failing", and something broken, throwing, failing or slow whose cause isn't known. Reason: a bug with an obvious cause stays on quick-spec's Quick route. Knock-on: none outside the new skill.
- **The fresh second opinion survives as a step.** After writing its own ranked hypotheses, the skill spawns one fresh reviewer with only the symptom, the red command and its output, and the code paths, then compares (bug mode's steps 1 to 3). Reason: keeps what bug mode did well. Knock-on: none; it reuses the fresh-reviewer rules by pointing at `review-code`, not by copying the shared block.
- **The fix follows the Quick route.** A fix with no behaviour decision is committed with its regression test and handed to `open-pr` (`fix/` prefix). A fix that needs a behaviour decision stops and names `quick-spec`. Reason: matches quick-spec §1. Knock-on: none to `open-pr` or `quick-spec`.
- **No pointer from build-from-spec, orchestrate-build or quick-spec in this spec.** Reason: spec 021 is changing build-from-spec and orchestrate-build now. Knock-on: a follow-up spec adds "a test that still fails after two fix attempts: run `diagnose`" to build-from-spec §1 once 021 is done.
- **Credit Pocock in the skill.** One `Source:` line naming `diagnosing-bugs` and its MIT licence. Reason: the steps are adapted from it. Knock-on: none.
- **No new script and no new log file.** The red command, confirmed hypothesis and regression test go in the PR body. Reason: the PR already carries the record. Knock-on: none.

## Out of scope
- Any pointer to `diagnose` from build-from-spec, orchestrate-build or quick-spec (follow-up, above)
- Performance profiling tools or a timing harness (the skill names "measure first" only)
- A human-in-the-loop script like Pocock's `hitl-loop.template.sh`
- Changing review-code's code mode, the shared review block or `check-shared.py`
- Bumping `core/.claude-plugin/plugin.json` (set at release)

## Design
None (no UI).

## Behaviour (the skill's steps)
1. **Red command.** Build one command that drives the real code path and checks the user's exact symptom, in this order of preference: a failing test, an HTTP call, a CLI run diffed against known-good output, a browser script, a replayed captured payload, a throwaway harness. It is done when it has been run at least once (invocation and output shown, secrets replaced by `<REDACTED>`), and it is red-capable, gives the same verdict every run (or, for a flaky bug, a stated reproduction rate), takes seconds and runs unattended.
2. **Reproduce and minimise.** Confirm it fails with the symptom the user described, not a nearby one. Cut inputs, config and steps one at a time, rerunning after each, until every remaining part is needed for red.
3. **Hypothesise.** Write 3 to 5 ranked, falsifiable hypotheses, each as "If <X> is the cause, then changing <Y> makes the command go green." Then run the fresh second opinion and compare. Show the user the ranked list; in an unattended run, go on with your ranking and say so.
4. **Probe.** Change one thing at a time, each tied to one hypothesis. Tag every debug log `[DEBUG-<4 hex>]`. For slowness, measure a baseline before changing anything.
5. **Fix.** Write the regression test at a seam that shows the real bug, watch it fail, fix, watch it pass, then rerun the step 1 command on the original scenario and see it green. If no such seam exists, say so in the PR instead of adding a shallow test.
6. **Clean up.** `grep` for the debug tag finds nothing; throwaway files are deleted; the confirmed hypothesis is in the commit message and PR body.

If no red command can be built: stop, run no hypothesis, and reply `No red command: <what was tried>`, asking for an environment that reproduces it or a redacted captured artifact.

## Acceptance criteria
- AC-29.1 `core/skills/diagnose/SKILL.md` exists with `name: "diagnose"` and a description that names "diagnose", "debug this" and a cause that isn't known. `python3 scripts/check-frontmatter.py` and `bash scripts/check-names.sh` pass.
- AC-29.2 The skill holds the six steps above in order, with the exact rule `No red command, no hypothesis.` before step 3, the step 1 done-list (run once with output shown, red-capable, same verdict every run, seconds, unattended) and `<REDACTED>` for secrets.
- AC-29.3 Step 3 asks for 3 to 5 ranked hypotheses in the `If <X> is the cause` form and includes the fresh second opinion from the old bug mode.
- AC-29.4 Step 4 says "one thing at a time" and tags logs `[DEBUG-`; step 6 greps the tag; step 5 reruns the step 1 command to green.
- AC-29.5 The skill has the `No red command: <what was tried>` stop, hands a fix with no behaviour decision to `open-pr`, names `quick-spec` for one that needs a decision, ends by running `add-to-glue`, and is at most 110 lines.
- AC-29.6 `core/skills/review-code/SKILL.md` has no bug mode: `grep -n -i "bug" core/skills/review-code/SKILL.md` returns nothing, and its description is "Review a code diff against its spec with fresh-context reviewers that never saw the conversation, then triage with the user." `python3 scripts/check-shared.py` passes.
- AC-29.7 No file under `core/skills/build-from-spec/`, `core/skills/orchestrate-build/` or `core/.claude-plugin/` changes (`git diff --name-only origin/main...HEAD`).
- AC-29.8 `CHANGELOG.md` ends with an `## Unreleased` heading (created if missing) holding one line for spec 029, and the docs rows below are in place.

## Tests
- `scripts/test_diagnose.sh` (new, in the style of `test_open-pr.sh`): greps the skill for each backticked phrase in AC-29.2 to AC-29.5 and checks `wc -l` (AC-29.2 to AC-29.5; the step order and step 1 done-list are checked by reading the skill); runs the review-code `grep` and description check (AC-29.6); runs the `git diff --name-only` check (AC-29.7); checks the CHANGELOG tail and the two docs rows (AC-29.8)
- `python3 scripts/check-frontmatter.py`, `bash scripts/check-names.sh`, `python3 scripts/check-shared.py` (AC-29.1, AC-29.6)

## Contracts
None.

## Files likely to change
- `core/skills/diagnose/SKILL.md` (new)
- `core/skills/review-code/SKILL.md` (description, pipeline lines, `Reference packs` line, `## Mode: bug` removed)
- `scripts/test_diagnose.sh` (new)
- `GLOSSARY.md`, `README.md`, `docs/skill-status.md`, `CHANGELOG.md`
- `specs/diagnose/029-diagnose.md`, `specs/diagnose/README.md` (status at close-out)

## Docs and guides to update
- `GLOSSARY.md` line 19: `review-code` (a code diff or a stubborn bug) becomes `review-code` (a code diff). No new glossary entry.
- `docs/skill-status.md`: review-code's note becomes `Spec 016: code mode; bug mode moved to diagnose (spec 029)`, and add `| diagnose | 2 | done | New: one red command before any hypothesis; replaces review-code's bug mode (spec 029) |`
- `README.md`: after the `make-verify` line, add `` - `diagnose` finds a bug's cause from one red command before any hypothesis. Its test: `bash scripts/test_diagnose.sh`. ``
- `CHANGELOG.md`: under `## Unreleased`, `- Spec 029: new diagnose skill: one command that goes red on the bug before any hypothesis, one change at a time, the same command green after the fix. review-code's bug mode moves into it`

## Findings
Builder notes, 10 Dec 2026.

**Unclear or wrong in the spec**
- Step order. Behaviour puts the open-pr hand-off in step 5 (Fix) and the clean-up in step 6. Followed literally, a small fix could reach `open-pr`, which can merge it, with debug logs still in it. The skill keeps six steps but moves the route choice (open-pr or quick-spec) to the end of step 6. This is a correction within scope, found in review.
- "step 6 greps the tag". A bare `grep -rnF "[DEBUG-" .` always matches the skill, the spec and the test in this repo, and vendored code in other repos. The skill greps the session's own tag and skips `.git`: `grep -rnF --exclude-dir=.git "[DEBUG-<4 hex>]" .`. It uses `grep -r`, not `git grep`, so untracked throwaway files are caught too.
- AC-29.2 says the step order and the step 1 done-list "are checked by reading the skill". The test also checks the six `## N.` headings are in order, and that the rule line sits above step 3, so a reader isn't the only check.

**Decisions the spec left open**
- The rule `No red command, no hypothesis.` sits at the end of step 2, just before step 3.
- The fresh second opinion keeps bug mode's reviewer prompt word for word, and points at `review-code`'s fresh-reviewer rules instead of copying the shared block.
- Tell Glue sends **PR opened** when the PR opens, and a **Note** on either stop.
- The skill-status row goes after `open-pr` (both wave 2). `make-verify` has no row there; not added (out of scope).

**Notes for the next builder**
- The follow-up spec (pointer from build-from-spec §1 to `diagnose`) can start once spec 021 lands.
- Spec 021 may also add a `## Unreleased` section to `CHANGELOG.md`. Whoever merges second should keep one `## Unreleased` heading with both lines.
- `scripts/test_core-rename.sh` and `scripts/test_save-exchange.sh` fail in a root cloud container with no `en_GB.UTF-8` locale. They fail on main too, so they are environment issues, not spec 029's.
