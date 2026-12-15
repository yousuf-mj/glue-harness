Glue ticket: glue-now-board
# 031: a board page on the laptop for Glue without a board

Status: done
Approved: 2026-12-14 (owner, with the "Decisions (Claude)" list)
Route: feature
Estimate: 60 minutes of agent time from approval to merged PR (estimate)
Measured: 7 min, first to last build commit · 8 ACs · real run yes · PR #100
Depends on: 028 (glue status, done), 030 (hand-off naming: build 031 after 030 merges, both change `glue_status.py`)
Ships in: glue-core, next patch release (version set at release)

## Scope
One stdlib Python script, `core/hooks/glue_board.py`, writes `<folder>/board.html`: a single page showing Owl's latest focus with time used against budget, the next step from the newest hand-off, and the open to-dos from `inbox.md`. `add-to-glue` and Owl rewrite it after they write to the folder under `board: none`.

## Why
Owner, 14 Dec 2026: "I need a visual board of what's going on, especially on the work profile." Work Glue has `board: none`, so nothing shows its state outside a chat.

## Decisions (owner, 14 Dec 2026, in chat)
- Form: a local HTML file on the laptop. Nothing leaves the laptop.
- Content: focus and time, next step, open to-dos. No journal, no projects.
- Layout: quick design B, two columns.
- Refresh: when a Glue skill writes. No background job.

## Decisions (Claude, 14 Dec 2026, for the owner to accept with the spec)
- The page is read-only. To-dos show a dot, not a tick box: a file page can't write back to `inbox.md`.
- Heading is `Glue` (the picture says "Glue · Work"): core names no profile.
- Minutes used are worked out in the page from `startedAt` and the laptop clock, and update each minute, so the number stays true between rewrites. A closed focus shows `checkedAt` minus `startedAt`.
- The page reloads itself every 60 seconds, so a rewrite shows without a manual refresh.
- Bar colour follows Owl's time check: green under budget, amber from 1x to 1.5x, red over 1.5x.
- The rules for "open line", "latest focus" and "newest hand-off" stay in one place: `glue_status.py` gains helpers that return data, and both scripts use them. `glue_status.py` output does not change.

## Out of scope
- Any write to `inbox.md`, `owl/`, `handoff/` or `journal/`
- The personal profile and the board artifact (spec 032)
- Journal, projects, areas, learnings or people on the page
- A background job, a file watcher or a local web server
- Notion: under `notes: notion` the script still reads files only

## Design
`docs/designs/glue-now-board-quick/chosen-work.png` (B). Left column 420px: dark card with status pill, focus text, minutes used as the large number, bar, started time and minutes left, then Next step. Right column: to-dos. System font. Below 800px wide the columns stack, focus first.

## Wording (all strings on the page)
| Where | Text |
|---|---|
| Heading / top right | `Glue` / `Updated HH:MM · Mon 14 Dec` |
| Focus label and pills | `Focus` with `Active`, `Done`, `Parked` or `Switched` |
| Time | `<used> of <budget> min`, `Started HH:MM`, then `<n> min left` or `<n> min over` |
| Closed focus | `Outcome: <outcome>` (or `Outcome: none`) |
| Next step label | `Next step` |
| To-do header / overflow | `To do · <n> open` / `and <n> more in inbox.md` |
| Empty states | `No focus set` · `No hand-off yet` · `No open to-dos` |

## Acceptance criteria
- AC-31.1 `python3 -I -S glue_board.py <folder>` writes `<folder>/board.html`, prints `Board written: <path>` and exits 0. Line 2 of the script is `# glue-scripts-version: 0.4.0` (corrected in the build from 0.3.0: spec 030 moved the shared string to 0.4.0).
- AC-31.2 Folder missing: prints `Glue folder not found: <path>`, creates nothing, exits 0. Any other failure prints `Board not written: <error>` and exits 0.
- AC-31.3 The page shows the latest focus by Owl's rule (highest date, then N, then later `startedAt`) with its status pill, budget and started time. With no focus file it shows `No focus set`.
- AC-31.4 The page shows the next step from the newest hand-off as `glue_status.py` reads it, or `No hand-off yet`.
- AC-31.5 To-dos are the open lines of `inbox.md` (start `- `, not `- [x]` or `- [X]`), newest first, at most 15, then `and <n> more in inbox.md`. A line that starts with a date shows it as `12 Dec` on the right. With none: `No open to-dos`.
- AC-31.6 `board.html` is one file with inline CSS and script, no `http://` or `https://` reference of any kind, and every value read from the folder is HTML-escaped.
- AC-31.7 `glue_status.py` output is unchanged: `scripts/test_glue-status.sh` passes without edits to its expected text.
- AC-31.8 Under `board: none`, `add-to-glue` runs the script after it appends its `inbox.md` line, and Owl runs it after it writes or closes a focus record. With a board set, neither runs it.

## Tests
`scripts/test_glue-board.sh`, fixtures in `tests/fixtures/glue-board/` (copied from `glue-status`, plus an empty folder). Seam: run the script, read the file.
- T1 -> AC-31.1: run on the fixture; file exists, stdout line, exit 0, version line.
- T2 -> AC-31.2: missing folder; stdout line, nothing created.
- T3 -> AC-31.3, AC-31.4: fixture focus text, pill, budget and next step are in the file; empty folder gives the two empty strings.
- T4 -> AC-31.5: 20 open lines and 2 ticked; 15 shown newest first, `and 5 more in inbox.md`, no ticked line.
- T5 -> AC-31.6: an inbox line `<script>alert(1)</script>` appears escaped; `grep -c 'https\?://'` is 0.
- T6 -> AC-31.7: `bash scripts/test_glue-status.sh` exits 0.
- T7 -> AC-31.8: the two skill files name `glue_board.py` under the `board: none` branch only (grep in `core/skills/add-to-glue/SKILL.md` and `core/skills/owl/SKILL.md`).

## Files likely to change
- `core/hooks/glue_board.py` (new), `core/hooks/glue_status.py` (helpers only), `scripts/test_glue-board.sh` (new), `tests/fixtures/glue-board/` (new)
- `core/skills/add-to-glue/SKILL.md` (board rule step 3: one sentence), `core/skills/owl/SKILL.md` (Record: one sentence), `core/skills/me/SKILL.md` (copy rule names the new script)
- `CHANGELOG.md` (an `## Unreleased` line), `specs/now-board/README.md`

## Docs and guides to update
- `README.md`, Claude app section, after the `glue_status.py` sentence: "`glue_board.py` writes `~/glue/board.html`: open it in a browser to see the focus, next step and to-dos."
- `docs/designs/REGISTER.md`: one row for the work board page, pointing at `chosen-work.png`.

## Default states
Page opens with both columns shown; nothing is collapsed, and nothing can be clicked except the browser's own reload.
