---
name: "diagnose"
description: "Find the cause of a bug from one command that goes red on the exact symptom, before any hypothesis: then rank hypotheses, change one thing at a time and see the same command go green after the fix. Use on 'diagnose', 'debug this', 'why is this failing', or when something is broken, throwing, failing or slow and its cause isn't known."
---

# Diagnose

For a bug whose cause isn't known. If the cause is obvious, skip this skill: it is a Quick fix (see `quick-spec` §1).

Source: adapted from Matt Pocock's [`diagnosing-bugs`](https://github.com/mattpocock/skills/blob/main/skills/engineering/diagnosing-bugs/SKILL.md) (MIT licence).

## 1. Red command
Build one command that drives the real code path and checks the user's exact symptom. Prefer, in this order:
1. A failing test
2. An HTTP call (`curl`)
3. A CLI run diffed against known-good output
4. A browser script
5. A replayed captured payload
6. A throwaway harness

The command is done only when all of these are true:
- It has been run at least once, with the invocation and its output shown. Replace secrets with `<REDACTED>`.
- It is red-capable: it can tell the bug is there.
- It gives the same verdict every run. For a flaky bug, state the reproduction rate (for example "red 7 of 10 runs").
- It takes seconds.
- It runs unattended, with no clicks or typing.

If no red command can be built, stop. Run no hypothesis and reply:

`No red command: <what was tried>`

Then ask for an environment that reproduces the bug, or a captured artifact (log, payload, recording) with secrets redacted.

## 2. Reproduce and minimise
- Run the command and confirm it fails with the symptom the user described, not a nearby one. A different error is a different bug.
- Cut inputs, config and steps one at a time, rerunning after each cut. Stop when every remaining part is needed for red.

No red command, no hypothesis.

## 3. Hypothesise
Write 3 to 5 ranked, falsifiable hypotheses, most likely first, each in this form:

`If <X> is the cause, then changing <Y> makes the command go green.`

Then get a fresh second opinion:
1. Keep your ranked list to yourself.
2. Spawn one fresh reviewer, following `review-code`'s rules for keeping a reviewer fresh. Give it only the symptom, the red command and its output, and the relevant code paths, with this prompt: "Diagnose the root cause. Say what evidence would confirm it."
3. Compare. Agreement raises confidence. Disagreement: add its hypothesis to the list and probe what separates them first.

Show the user the ranked list before probing. In an unattended run, go on with your own ranking and say so.

## 4. Probe
- Change one thing at a time, each tied to one hypothesis. Rerun the red command after each change.
- Undo a change that didn't turn the command green before trying the next.
- Tag every debug log you add with one tag for the session, `[DEBUG-<4 hex>]` (for example `[DEBUG-3fa1]`), so step 6 can find them all.
- For slowness, measure a baseline before changing anything, and compare every change against it.

A hypothesis is confirmed when its change turns the command green and undoing it turns it red again.

## 5. Fix
1. Write the regression test at a seam that shows the real bug, not a shallow stand-in.
2. Watch it fail.
3. Fix the code.
4. Watch it pass.
5. Then rerun the step 1 command on the original scenario and see it green.

If no seam can show the real bug, don't add a shallow test: say so in the PR.

Don't commit yet: clean up first.

## 6. Clean up
- `grep -rnF --exclude-dir=.git "[DEBUG-<4 hex>]" .` with your own tag (for example `"[DEBUG-3fa1]"`) finds nothing: no debug log is left.
- Throwaway files (harness, captured payloads, scratch scripts) are deleted.

Then pick the route, as `quick-spec` §1 does:
- **No behaviour decision:** commit the fix with its regression test, the confirmed hypothesis in the commit message, and hand it to `open-pr` (`fix/` prefix). The PR body holds the confirmed hypothesis, the red command and the regression test.
- **Needs a behaviour decision** (what the product should do is unclear): stop, show the user the confirmed cause, and name `quick-spec` as the next step.

No new log file: the PR is the record.

## Tell Glue (last step, every time)
When this skill finishes, before the final reply, run `add-to-glue` so Glue shows what happened. Don't ask first and don't skip it. If Glue can't be reached, say so in one line and carry on.

- When the PR opens: **PR opened** event.
- A stop at `No red command` or at a behaviour decision: a **Note** event naming the bug and where it stopped.
- **No board:** follow `add-to-glue`'s board rule. Under `board: none`, create, move and key nothing; `add-to-glue` writes the event to `inbox.md` instead.
