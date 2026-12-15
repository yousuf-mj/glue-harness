# 033: to-dos, epics and a Today strip on the laptop board

Status: done
Approved: 2026-12-15 (owner, with the "Decisions (Claude)" list, the done change and category filters)
Route: feature
Estimate: 7–15 min agent time, first to last build commit (estimate, like 031 (7 min, 8 ACs, real run) and 032 (10 min, 7 ACs, real run))
Measured: 6 min, first to last build commit · 10 ACs · real run yes
Depends on: 031 (done)
Ships in: glue-core, next patch release

## Scope
The laptop board (`board.html`, spec 031) shows only real to-dos, grouped by epic and sorted by priority, with ideas and Glue's own notes in two collapsed lists. A Today strip shows today's meetings, free gaps, plan and focus changes. Yousuf sets priority and epic by telling Owl in chat or by editing `inbox.md` by hand.

## Why
Owner, 15 Dec 2026: the board is "a large 105 thing list". Most lines are Glue notes (builds, hand-offs, PRs), not things for him to do. He wants epics, his own priorities, and the day's plan and calendar on the board.

## Decisions (owner, 15 Dec 2026, in chat)
- To-dos: lines tagged `(todo)` or with a priority P1–P3. Ideas go in their own list. Everything else goes in the Glue log.
- `(from journal)` lines and Glue edits are not to-dos unless they carry `(todo)` or a priority.
- Priority and epic are set by telling Owl in chat, or by editing `inbox.md` by hand. No clicking on the page.
- Owl can also mark a line done when told, so finished to-dos leave the board (owner, at approval).
- Category filters on the page: one tick box per category, all ticked by default, choices remembered in the browser (owner, 15 Dec, after approval).
- Today strip: meetings and free gaps, today's plan (up to 3 items), and the focus switch log.
- Existing lines: after the build, Claude proposes an epic and priority for each open to-do, and Yousuf confirms before `inbox.md` changes.

## Decisions (Claude, 15 Dec 2026, for the owner to accept with the spec)
- Line tokens: priority is `P1`, `P2` or `P3` as its own `·` segment; epic is a `· epic: <Name>` segment. The board reads both anywhere in the line.
- Epic names are the 12 epics from the 14 Dec workload page: Career framework, Engineering health, Standardisations, Tooling, AI project usage, Learn the products, Onboarding guide, MR review process, Talks with people, Techlog review, Redline, Glue. Any other name is shown as written.
- A line tagged `(todo)` whose text starts `glue:` or `glue-harness:` goes to the Glue log unless it has a priority.
- The calendar reaches the page through `owl/today.json`, written by Owl, because the page can't read Outlook.
- A line's category is its first `(tag)` after the date and any `P` segment (`todo`, `build`, `feedback`, `idea`, `handoff`, `decision`, `spec`, `pr`, …). With none, a line ending `(from journal)` is `from journal`; any other line is `other`.
- Filters only show or hide lines in the page. They never write to the folder. Choices are kept in the browser's local storage, and a page with no storage starts with everything ticked.

## Out of scope
- Clicking on the page to change anything; a local server; any write by the page
- Ticking lines from the page
- The personal profile's board artifact (spec 032)
- Changes to the morning briefing's message format

## Acceptance criteria
- AC-33.1 An open `inbox.md` line is a **to-do** if it has `(todo)` or a `P1`–`P3` segment (except the `glue:` rule above), an **idea** if it has `(idea)` or `(parked)` and is not a to-do, and a **log** line otherwise.
- AC-33.2 To-dos are grouped under their epic. Epics are ordered by their best priority (P1 first), then by name; `No epic` comes last. Inside an epic: P1, P2, P3, no priority, then newest first. Each to-do shows its priority pill and date.
- AC-33.3 Ideas and Glue log are two collapsed sections with their counts (`Ideas · <n>`, `Glue log · <n>`), newest first, at most 30 each, then `and <n> more in inbox.md`. The header count is `To do · <n>` (to-dos only).
- AC-33.9 A filter bar above the lists has one tick box per category found, each with its count, plus `All` and `None`. All are ticked on first open. Unticking a category hides its lines in To do, Ideas and Glue log, and the counts in those headers show only what is visible. The choice survives the page's 60-second reload.
- AC-33.4 When `owl/today.json` has today's date, the Today strip shows meetings (`HH:MM–HH:MM subject`), free gaps, and up to 3 plan items, with done items ticked. Otherwise it shows `No plan for today`.
- AC-33.5 The Today strip lists today's focus records in start order: focus, status pill, `<used> of <budget> min`. With none: `No focus yet today`.
- AC-33.6 Owl writes `owl/today.json` at the morning briefing and at each focus change, with `{date, writtenAt, meetings: [{start, end, subject}], free: [{start, end}], plan: [{text, skill, done}]}`, then rebuilds the board. It stores no attendees or bodies.
- AC-33.7 When Yousuf tells Owl a priority, an epic or done for a line, Owl changes only that line: it adds or replaces the `P` and `epic:` segments, or for done turns `- ` into `- [x] ` and adds ` Done YYYY-MM-DD` at the end. Owl shows the old and new line and rebuilds the board. Every other line stays byte-for-byte the same. Owl never marks a line done without being told.
- AC-33.8 The page still meets AC-31.6 (one file, no `http(s)://`, everything escaped), and `glue_status.py` output is unchanged.
- AC-33.10 Line 2 of `glue_board.py` and `glue_status.py`, and the string in `me`, move to `# glue-scripts-version: 0.4.1`, so `me` copies the new board over an existing 0.4.0 copy (owner, 15 Dec 2026, after the build).

## Tests
`scripts/test_glue-board.sh` gains cases; fixtures in `tests/fixtures/glue-board-033/` (corrected in the build: a new folder, so 031's fixture keeps its own counts). Seam: run the script, read the file.
- T1 -> AC-33.1, AC-33.3: a fixture with 2 `(todo)`, 1 `P2` line, 1 `(todo) glue:` line, 2 `(idea)`, 3 `(build)` gives `To do · 3`, `Ideas · 2`, `Glue log · 4`.
- T2 -> AC-33.2: to-dos in 2 epics plus 1 with no epic appear in the stated order.
- T3 -> AC-33.4, AC-33.5: a `today.json` for today shows its meetings, gaps and a ticked plan item, and two focus files show in start order; yesterday's `today.json` gives `No plan for today`.
- T4 -> AC-33.8: an `epic: <script>` line appears escaped; `bash scripts/test_glue-status.sh` exits 0.
- T6 -> AC-33.9: headless Chrome on the T1 fixture page, driven over the DevTools protocol by `scripts/board_filters_check.mjs` (corrected in the build: Playwright isn't on the laptop, and this needs no download): all boxes ticked at first; unticking `build` hides the 3 build lines and shows `Glue log · 1`; `None` then ticking `idea` shows only the 2 ideas; after reload the choice is kept.
- T1 of 031 and T1, T8 of 030 -> AC-33.10: updated to `0.4.1`.
- T5 -> AC-33.6, AC-33.7: `core/skills/owl/SKILL.md` names `owl/today.json` with the fields above and the priority, epic and done edit rule (grep).

## Contracts
New file `owl/today.json` (fields in AC-33.6). New `inbox.md` segments: `P1|P2|P3` and `epic: <Name>`.

## Files likely to change
- `core/hooks/glue_board.py`, `core/hooks/glue_status.py` (helpers only), `scripts/test_glue-board.sh`, `tests/fixtures/glue-board/`
- `core/skills/owl/SKILL.md` (Calendar rules, Record, a short "Priority and epic" rule; the move below)
- `core/skills/add-to-glue/SKILL.md` (to-dos it parks get `(todo)`, plus a priority or epic when the user gave one)
- `CHANGELOG.md`, `specs/now-board/README.md`

**Moves:** Owl's "never ticks or edits inbox lines" rule changes to "edits a line's `P` and `epic:` segments, or marks it done, only when Yousuf asks".

## Docs and guides to update
- `README.md`, Claude app section: add "Tell Owl 'P1, epic Redline' or 'done' for a line to set its priority and epic or tick it off; the board groups to-dos by epic."

## Default states
Ideas and Glue log start collapsed. Filter bar: every category ticked on first open, then the last choice in this browser. The Today strip is always open. To-do epics are always open.
