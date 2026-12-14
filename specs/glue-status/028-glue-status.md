# 028: glue status reads Glue state in one call

Status: done
Approved: 2026-12-10 (owner, in advance, lunch run)
Route: feature
Estimate: 60 minutes of agent time from approval to merged PR (estimate)
Measured: 3 min, first to last build commit · 9 ACs · real run no · PR #82
Depends on: none
Ships in: glue-core, next patch release (version set at release)

## Scope
One stdlib Python script, `core/hooks/glue_status.py`, that prints a short read of the Glue folder in one call: open inbox lines, today's journal, the latest Owl focus, and the newest hand-off's path and next step. The `me` skill (which covers "pick up handoff") and `add-to-glue` use it instead of separate file reads.

## Why
Inbox, 4 Dec 2026: a simple request took 20 seconds across 4 tool calls just to read Glue. `learnings.md` (explain-usage, 1 Dec 2026): cost is driven by turn count and tool calls, not task size. One call instead of four cuts both.

## Decisions (Claude, 10 Dec 2026, pre-approved by owner)
- Script lives in `core/hooks/` next to `mark.py`: that is where scripts copied into `$G/.glue/` already live and carry `glue-scripts-version`.
- It runs from `$G/.glue/glue_status.py` in both Claude Code and the Claude app: one path to document; the copy rule already works for `mark.py`.
- Version line `# glue-scripts-version: 0.3.0`, and `me` carries the same string: the shell call checks line 2 itself, so no extra read is needed unless the copy is stale.
- Used only when the profile has `board: none` and `folder:` set: with a board, inbox and Owl live on the board (the personal profile keeps only telemetry in the folder).
- Under `notes: notion`, skills ignore the Inbox and Journal sections and read those through `add-to-glue`'s Notes rule: the script reads files only and calls no network.
- "Open" inbox line: starts `- ` and not `- [x]` or `- [X]`; this matches Owl's sweep rule.
- Inbox shows the newest 15 open lines, newest first: the file is appended to, so newest is last; older lines are Owl's sweep's job.
- Journal shows the last 12 non-empty lines of `## Log`: enough for "what did I just do" without the whole day.
- Owl focus is the latest focus by Owl's own rule (highest date, then N, then `startedAt`), shown with its status even when not `active`: a parked focus is still the thing to resume. Reads `focus-*.json` (what exists today) and `focus-*.md` with front matter (what `owl/SKILL.md` describes).
- Hand-off next step: the text under the first heading containing "next step" (any case): the 20-turn hand-off format uses `## One next step`.
- Every printed line is cut at 160 characters and the next step at 300; total output at most 50 lines: bounded so the read never floods the context.
- Never fails: a missing folder prints one line; a missing or unreadable file prints a short note in its section; exit code is always 0.
- The 20-turn rule in `~/glue/standing-rules.md` stays as it is: it is private and outside this repo, and `me` (loaded every session) says how to do the pick-up.
- Owl and journal adopting the script is a follow-up spec: spec 027 is changing `core/skills/owl/` and `core/skills/journal/` in parallel.

## Out of scope
- Any change under `core/skills/owl/` or `core/skills/journal/` (follow-up after spec 027)
- Writing to Glue; reading Notion or the board; the sweep, learnings or people files
- A SessionStart hook that prints status (it would add tokens to every turn)
- Changing `mark.py`, `telemetry_report.py` or their version lines
- Bumping `core/.claude-plugin/plugin.json`

## Design
None (no UI). Output format is under Contracts.

## Acceptance criteria
- AC-28.1 `core/hooks/glue_status.py` exists, line 2 is `# glue-scripts-version: 0.3.0`, and it runs under `python3 -I -S` (stdlib only).
- AC-28.2 `glue_status.py <folder> --today 2026-12-10` on the fixture prints the four sections in the Contracts format: the newest 15 open inbox lines newest first, then `…and <n> more`; no `- [x]` line appears.
- AC-28.3 The Journal section shows the last 12 non-empty `## Log` lines of `journal/2026-12-10.md` and the total line count.
- AC-28.4 The Owl line names the latest focus by Owl's rule across `.json` and `.md` files, with its status, budget and start time; for a non-`active` focus it also prints `Outcome:`.
- AC-28.5 The Hand-off section names the newest `handoff/*.md` and its next-step text.
- AC-28.6 Missing pieces: an empty folder prints all four sections with `none` or `no file`; a folder that doesn't exist prints only `Glue folder not found: <path>`; a malformed focus file prints `unreadable <file>`. Exit code is 0 every time, and the fixture's files are unchanged after a run.
- AC-28.7 Bounded and fast: no output line over 160 characters (next step: 300), at most 50 lines in all, and a fixture run takes under 1 second.
- AC-28.8 `core/skills/me/SKILL.md` has a "Glue state in one call" bullet: under `board: none` with `folder:` set, for "pick up handoff" or any step needing two or more of inbox, journal, Owl focus or hand-off, run one shell call that checks the copy's version string (`# glue-scripts-version: 0.3.0`), copies the core file into `$D/` only if it differs, and runs it; then read only files the output names (for pick-up, the hand-off file). `core/skills/add-to-glue/SKILL.md` step 6 uses that same run as its folder-reachable check under `board: none`.
- AC-28.9 No file under `core/skills/owl/` or `core/skills/journal/` differs from `origin/main`; `CHANGELOG.md` ends with an `## Unreleased` section naming spec 028; `plugin.json` is unchanged.

## Tests
- `scripts/test_glue-status.sh`, using the fixture `tests/fixtures/glue-status/` (20 open and 5 `[x]` inbox lines, one 200-character line, a journal day with 20 log lines, `owl/focus-2026-12-10-1.json` done, `focus-2026-12-10-2.json` parked, `focus-2026-12-09-1.md`, two hand-offs) and an empty temp folder:
  - T1 version line, `python3 -I -S` run succeeds (AC-28.1)
  - T2 inbox count, order, `…and 5 more`, no `[x]` (AC-28.2)
  - T3 journal lines and count (AC-28.3)
  - T4 picks `focus-2026-12-10-2.json`, prints `parked` and `Outcome:` (AC-28.4)
  - T5 newest hand-off path and its next step (AC-28.5)
  - T6 empty folder, missing folder, malformed focus (temp copy), exit 0, fixture checksum unchanged (AC-28.6)
  - T7 line lengths, line count, wall time under 1 s (AC-28.7)
  - T8 greps `me` and `add-to-glue` for `glue_status.py`, "pick up handoff" and the exact version string, which must equal script line 2 (AC-28.8)
  - T9 `git diff --name-only origin/main -- core/skills/owl core/skills/journal core/.claude-plugin/plugin.json` is empty; last `## ` heading in `CHANGELOG.md` is `## Unreleased` (AC-28.9)
- `python3 scripts/check-frontmatter.py` and `bash scripts/check-names.sh` still pass.

## Contracts
`python3 glue_status.py <glue-folder> [--today YYYY-MM-DD]` (default today: Europe/London). Output, in this order:
```
Glue status · 2026-12-10 · <folder>
## Inbox: <n> open (newest 15)        | ## Inbox: no inbox.md
- <line>   …and <n> more
## Journal 2026-12-10: <n> lines (last 12)   | ## Journal 2026-12-10: no file
- <line>
## Owl focus: <focus> · <status> · budget <n> min · started HH:MM   | ## Owl focus: none
Outcome: <outcome>                    (only when status isn't active)
## Hand-off: handoff/<file>.md        | ## Hand-off: none
Next step: <text>                     | Next step: not found in file
```

## Files likely to change
- `core/hooks/glue_status.py` (new), `scripts/test_glue-status.sh` (new), `tests/fixtures/glue-status/` (new)
- `core/skills/me/SKILL.md`, `core/skills/add-to-glue/SKILL.md`
- `CHANGELOG.md` (an `## Unreleased` line, no version), `specs/glue-status/README.md` (status)

## Docs and guides to update
- `README.md`, Claude app section: after the `mark.py` sentence add "`glue_status.py` is copied there too and reads inbox, journal, Owl focus and the latest hand-off in one call."
- `docs/skill-status.md`: `me` row Notes gains "Spec 028: Glue state in one call".

## Findings
Builder notes, 10 Dec 2026 (unattended build, `feat/028-glue-status`).

**Unclear or wrong in the spec**
- The README sentence in "Docs and guides to update" says `glue_status.py` "is copied there too", after a sentence that names `~/glue/.glue/telemetry/`. The script goes to `~/glue/.glue/` (the Decisions say `$G/.glue/glue_status.py`). I used the spec's exact words; a later docs pass can name the folder.
- "Newest hand-off" didn't say how to compare. I used the file name, because hand-offs are named `YYYY-MM-DD-HHMM.md`, and only names in that form count (review found `README.md` would otherwise win). Modification times aren't stable in a git checkout.
- The Contracts show `(newest 15)` on every inbox header. I print it only when there are more than 15 open lines, so `## Inbox: 3 open` doesn't claim to cut anything.

**Decisions the spec left open**
- A malformed focus file is checked only when it is in the latest group (highest date, then N). If every file in that group is unreadable, the header reads `## Owl focus: unreadable owl/<file>`; Owl doesn't fall back to an older focus, so nor does this.
- `startedAt` is shown as the `HH:MM` stored in the file, without converting to London time, and the same-date-and-N tie-break compares `startedAt` as text. Both are right while Owl writes one offset; mixed offsets would need real time parsing.
- The spec's 50-line limit is met by construction (at most 36 lines), so the script has no separate cap. A cap no test can reach was removed under build-from-spec's mutation rule.
- The `me` shell line runs the core copy when the Glue folder is missing, so it prints `Glue folder not found:` and creates nothing (the first version ran `mkdir -p "$D"`, which created the folder; found in review).

**Surprises in the code**
- `scripts/test_core-rename.sh` (T2) and `scripts/test_save-exchange.sh` (T2) fail in a cloud container, before and after this change: one expects `mv` to fail but runs as root, the other needs the `en_GB.UTF-8` locale.

**Notes for the next builder**
- Owl and journal adopting the script (the follow-up after 027) can drop their own reads of `inbox.md`, `journal/` and `owl/focus-*` under `board: none`.
- `glue_status.py` carries `glue-scripts-version: 0.3.0`; `mark.py` stays at 0.2.0. Bump both strings (script line 2 and `me`) together; T8 checks they match.
