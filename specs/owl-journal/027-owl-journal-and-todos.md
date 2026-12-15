# 027: Owl logs focus changes to the journal and shows the top 3 to-dos

Status: done
Approved: 2026-12-10 (owner, in advance, lunch run)
Route: feature
Estimate: 60 minutes of agent time from approval to merged PR (estimate)
Measured: 4 min, first to last build commit · 9 ACs · real run no · PR #80
Depends on: none
Ships in: glue-core, next patch release (version set at release)

## Scope
Owl writes one journal line each time a focus is set, done, parked or switched. At the first focus of the day, Owl also shows the top 3 open to-dos from `inbox.md`, each with a suggested 30-minute slot from today's free time, and books slots only after a yes.

## Why
Owl's focus records stay in `owl/`, so focus lines reach the journal only when someone types them, with mixed tags (`start`, `done`, and "done … parked" on 9 and 10 Dec). Open to-dos in `inbox.md` get no reminder until the weekly sweep finds them at 14+ days old. Ideas: `~/glue/projects/glue-harness/idea-owl-journal.md`, `~/glue/projects/glue-harness/idea-morning-brief-todos.md`.

## Decisions (Claude, 10 Dec 2026, pre-approved by owner)
- **Journal tag:** one new tag, `focus`, added to the journal skill's list; the journal skill keeps owning the line format. Reason: none of `did`, `decide` or `open` fits a set or a park, and today's ad hoc `start`/`done` lines show the gap.
- **Line text:** `<change>: <focus>`, plus ` · <outcome>` and `(<used> of <budget> min)` when a focus closes. Reason: the outcome is what the evening summary needs (resolves open question 1).
- **Line time:** the record's `startedAt` for set and `checkedAt` for a close, so the line is the same on any re-run. Reason: an exact-line check then stops duplicates, and resuming a focus later in the day still gets its own line.
- **Meeting choice:** "wrap up" writes no line; "park" writes the normal `parked` line. Reason: only focus changes are logged (resolves open question 2).
- **To-do or not:** use the markers the inbox already has: `- [x]`, `Idea:`, `(handoff)`, add-to-glue's event names, and `P1`–`P3`. No new tags. Reason: every open to-do in today's inbox matches, and no writer has to change (resolves "tag or guess").
- **Records stay in the inbox.** Reason: add-to-glue's Notion catch-up checks for duplicates against `inbox.md` lines, so moving them would change add-to-glue.
- **Future-dated lines are skipped** (for example the 2027-03-08 clocks-change line). Reason: they are reminders for that date.
- **Lines with no priority** come after `P3`. Reason: journal open loops arrive with no priority and should still show.
- **When:** at the first focus of the day only (no `owl/focus-<today>-*` record yet). Reason: once a day is a reminder, not noise.
- **Board and notes:** to-dos run under `board: none` only, and not with `notes: notion`. Reason: the owner's profile is `board: none`, and the Notion inbox has its own Done field.
- **Slots:** 30 minutes each, cut from free gaps of 30 minutes or more, earliest first, no overlap. Reason: to-dos carry no estimate, and 30 minutes fits most of them.
- **Booking:** one multi-select question; subject `🦉 To-do: <text>`, shown as busy. Reason: the 🦉 prefix already marks Owl's events, so they never count as meetings (resolves the booking question; a yes comes first).
- **Parsing:** in `core/skills/owl/scripts/inbox_todos.py`, with the rules in `core/skills/owl/references/inbox-todos.md` for the Claude app, where the script can't run. Reason: spec 028 owns `glue status` and `core/hooks/`.

- Owl records: `~/glue/owl/` holds `focus-*.json` files today, while `owl/SKILL.md` describes `focus-*.md` with front matter. Read the time fields from whichever exists; don't change the record format in this spec.

## Out of scope
- Any `glue status` script, and any new or changed file under `core/hooks/` (spec 028)
- Walking the whole open list or asking for priorities and deadlines (the wider idea in the 2026-12-01 inbox line)
- Changing how add-to-glue, journal open loops or anyone else write `inbox.md`
- To-dos from a board's `inbox` collection or the Notion inbox
- Ticking or editing inbox lines; the built-in `/morning` brief

## Design
None (no UI).

## Acceptance criteria
- AC-27.1 `core/skills/journal/SKILL.md` lists the tag `focus` ("a focus set, done, parked or switched, written by Owl"). Its evening wrap pulls an Owl focus record only when today's file has no `· focus ·` line naming that focus.
- AC-27.2 `core/skills/owl/SKILL.md` says Owl appends one line to today's journal on each focus change, with the journal skill's step 1 append (or its Notes rule under `notes: notion`), in exactly these shapes:
  `- HH:MM · focus · set: <focus> (<budget> min)`
  `- HH:MM · focus · <done|parked|switched>: <focus> · <outcome> (<used> of <budget> min)`
  A switch writes the `switched` line, then the new `set` line. HH:MM comes from `startedAt` (set) or `checkedAt` (close).
- AC-27.3 Before it appends, Owl skips the line if exactly the same line is already in today's file (`grep -qxF`). Owl writes no journal line for time checks, hand-offs, sweeps, a "wrap up" choice or a new budget. When the Glue folder can't be reached, Owl writes no line and adds no message beyond `Glue folder not reachable`.
- AC-27.4 `python3 core/skills/owl/scripts/inbox_todos.py <inbox.md> [--today YYYY-MM-DD] [--free "HH:MM-HH:MM,…"] [--limit 3]` prints one tab-separated line per to-do: priority (`P1`, `P2`, `P3` or `-`), date, slot, then the text after the priority. A to-do is a line matching `- YYYY-MM-DD · [P<n> · ]<text>` that is dated today or earlier, and whose text doesn't start with `Idea:`, `Stage finished:`, `PR opened:`, `PR merged:`, `Deploy succeeded:` or `Note:` and doesn't contain `(handoff)`. Ticked (`- [x]`) lines and lines with no leading `- ` are skipped.
- AC-27.5 Order: `P1`, `P2`, `P3`, then no priority; within each, the oldest date first, then the order in the file. At most `--limit` lines (default 3). An empty or to-do-free inbox prints nothing and exits 0. A missing file prints `No inbox.md at <path>` to stderr and exits 1.
- AC-27.6 Slots: with `--free`, each to-do in turn gets the earliest 30-minute piece of a free gap not yet used (`10:00-10:30`), or `no slot` when none is left; `--free ""` means none. Without `--free`, the slot column is `-`.
- AC-27.7 Owl's section 1, under `board: none` without `notes: notion` and with no `owl/focus-<today>-*` record yet, shows `📝 To-dos` after the `📅 Free:` line: up to 3 lines `<n>. <text, up to 70 characters> · <priority> · 🕒 <slot>`. It shows `📝 No open to-dos` when the script prints nothing, and leaves out `· 🕒 <slot>` when the calendar isn't connected. In the Claude app, Owl applies `references/inbox-todos.md` by reading `inbox.md`.
- AC-27.8 When at least one slot was offered, Owl asks one multi-select question: book which slots (each to-do with its slot, plus "None"). It creates events with `calendar.create` only for the ones picked, with subject `🦉 To-do: <text, up to 60 characters>`, shown as busy. "None", no answer or an unattended run books nothing. The calendar rules list this as Owl's third kind of event.
- AC-27.9 `CHANGELOG.md` has one line for this spec under `## Unreleased`. Against `origin/main`, the build changes neither `core/.claude-plugin/plugin.json` nor anything under `core/hooks/`. `python3 scripts/check-frontmatter.py` passes.

## Tests
- `scripts/test_owl-journal.sh`, through the script's command line with a fixture inbox written by the test (one line of each kind, a future date, ties and an untagged to-do): selection (AC-27.4), order, limit, empty and missing file (AC-27.5), and slots with and without `--free` (AC-27.6)
- Same script, by reading `core/skills/journal/SKILL.md` and `core/skills/owl/SKILL.md` for the exact strings above: AC-27.1, AC-27.2, AC-27.3, AC-27.7, AC-27.8
- Same script, with `git diff --name-only origin/main...HEAD` and `grep`: AC-27.9; plus `python3 scripts/check-frontmatter.py`

## Contracts
None. The script is internal to Owl.

## Files likely to change
- `core/skills/owl/SKILL.md`, `core/skills/journal/SKILL.md`
- `core/skills/owl/scripts/inbox_todos.py` (new), `core/skills/owl/references/inbox-todos.md` (new)
- `scripts/test_owl-journal.sh` (new)
- `CHANGELOG.md` (line under `## Unreleased`; don't bump `core/.claude-plugin/plugin.json`)
- `docs/skill-status.md`, `specs/owl-journal/README.md`

## Docs and guides to update
- `docs/skill-status.md`: owl row's notes gain "logs focus changes to the journal; shows the top 3 inbox to-dos with slots (spec 027)"; journal row gains "`focus` tag from Owl (spec 027)"
- `specs/owl-journal/README.md`: set 027 to done when merged

## Findings
Written by the builder, 10 Dec 2026.

**Unclear or wrong in the spec**
- AC-27.9 asks for a line under `## Unreleased`, but `CHANGELOG.md` on main had no such section. The build adds `## Unreleased` at the end of the file, which is oldest-first. Other specs in the same run will add the same heading, so expect a small merge conflict there.
- AC-27.2's close shape always has ` · <outcome>`, but a switched or parked focus may have no outcome. Decided: write `none`, so a re-run writes the same line and `grep -qxF` still stops duplicates.
- AC-27.8 gives a 60-character subject but no cut rule. Decided: the same rule as the 70-character display (cut at 59 and add `…`).
- "Docs and guides" says to set 027 to done in the index "when merged". build-from-spec sets it at close-out, so the index says done in the PR, and it becomes true when the PR merges.

**Decisions the spec left open**
- `--free` takes 24-hour `HH:MM-HH:MM` gaps. It also accepts the en dash from the `📅 Free:` line, and merges overlapping gaps so the "no overlap" decision holds even if the input overlaps. Both came from the review, and each has a test.
- A missing `inbox.md` shows `📝 No open to-dos` in Owl, and the to-dos are skipped when the Glue folder can't be reached (the folder rule already says to run the focus without records).
- The priority column shows `-` for a to-do with no priority, exactly as the script prints it.

**Surprises in the code**
- `scripts/test_core-rename.sh` (T2) and `scripts/test_save-exchange.sh` (T2) fail on a clean main in a cloud container. One test expects a failed `mv`, which still works as root, and the other expects the `en_GB.UTF-8` locale, which isn't installed. Not caused by this spec.
- Owl's records are described as `focus-*.md`, but the live folder holds `focus-*.json`. The new text says to read times from whichever exists, and the record format is unchanged.

**Notes for the next builder**
- The AC-27.3 and AC-27.7 tests only check that the strings exist in `owl/SKILL.md`. They don't check placement, such as the to-dos coming right after the `📅 Free:` line.
- `references/inbox-todos.md` and `inbox_todos.py` must stay in step. A change to one needs the same change to the other.
