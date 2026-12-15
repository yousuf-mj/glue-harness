Glue ticket: glue-now-strip
# 032: a Now strip on the Glue board

Status: done
Approved: 2026-12-14 (owner, with the "Decisions (Claude)" list)
Route: feature
Estimate: 60 minutes of agent time from approval to published page (estimate)
Measured: 10 min (to publish), first to last build commit · 7 ACs · real run yes · PR #100
Depends on: none (031 is built first by the owner's choice, but shares no code)
Ships in: the board artifact (personal profile `board:`), published after a check on a test copy

## Scope
The board's first screen gets one section above the projects list: the latest Owl focus with time used against budget, counts of tickets In progress, Ready to release and To do, and the list of tickets in progress. It reads data the board already has and writes nothing.

## Why
Owner, 14 Dec 2026: wants to see what's going on at a glance, often on his phone. Today the first screen is the projects list.

## Decisions (owner, 14 Dec 2026, in chat)
- Layout: quick design P2 (strip plus what's moving).
- No "Waiting on you" tag.
- No "Next" line. While a focus is active the strip shows no outcome; once it is closed it shows the outcome Owl recorded.

## Decisions (Claude, 14 Dec 2026, for the owner to accept with the spec)
- Counts cover every project and leave out `done`, `wont_do` and `backlog`.
- The in-progress list shows every `in_progress` ticket, most recently updated first, with no cap: there are 2 today.
- The strip is the same on phone and laptop, and is not hidden for any viewer: it shows nothing the board doesn't already show.
- The strip keeps the board's current look (`slip`, `kicker`, `pill`, `row` classes). No new colours or fonts.

## Out of scope
- Any restyle of the board, or changes to Projects, Inbox, Pull requests or Catch-up
- Round 2 features (dropped by the owner, 14 Dec 2026)
- Hiding `inbox` documents that have `notesTarget` (open question on the Glue revamp epic)
- New fields on `owl` or `tickets`; any change to Owl or add-to-glue
- The work profile (spec 031)

## Design
`docs/designs/glue-now-board-quick/chosen-personal.png`, right-hand phone (P2), without the yellow tag and with the Next line replaced as decided above.

## Wording (all new strings)
| Where | Text |
|---|---|
| Label and pills | `Now` with `Active`, `Done`, `Parked` or `Switched` |
| Time | `<used> of <budget> min · started HH:MM` |
| Closed focus | `Outcome: <outcome>` (omitted when empty) |
| Counts | `In progress` · `Ready to release` · `To do` (wording rows 3, 4, 2) |
| List header | `In progress` |
| Ticket line 2 | `<project name> · PR #<n> <open|merged>` or `<project name> · no pull request` |
| Empty states | `No focus set` · `Nothing in progress` |

## Acceptance criteria
- AC-32.1 The strip is the first section on the board's first screen at 390px and at 1280px wide, above the projects list.
- AC-32.2 It shows the latest `owl` focus document by Owl's rule (highest `date`, then N from the id `focus-<date>-<n>`, then later `startedAt`): focus text, status pill, budget and start time in London time. With no focus document it shows `No focus set`.
- AC-32.3 Minutes used: for an `active` focus, now minus `startedAt`, updated each minute while the page is open; otherwise `checkedAt` minus `startedAt`. The bar is green under budget, amber from 1x to 1.5x, red over 1.5x.
- AC-32.4 A focus that is not `active` shows `Outcome: <outcome>`; an `active` one shows no outcome line.
- AC-32.5 The three counts equal the number of `tickets` documents with `state` `in_progress`, `ready_to_release` and `todo`.
- AC-32.6 Every `in_progress` ticket is listed with its title, project name and pull request state, most recently updated first; tapping one opens that ticket the way a board row does today. With none: `Nothing in progress`.
- AC-32.7 The strip makes no database write, and every value from the database is rendered as text, never as HTML.

## Tests
Playwright in headless Chrome against the built page with a stand-in `window.claude` (in-memory `db`, the pattern used for the ticket board on 18 Nov). Seam: the rendered page.
- T1 -> AC-32.1: at both widths the strip's top is above the projects list's top.
- T2 -> AC-32.2, AC-32.4: three focus documents; the latest by the rule is shown; a closed one shows its outcome, an active one none; an empty `owl` shows `No focus set`.
- T3 -> AC-32.3: clock fixed at start + 30 min with budget 20 gives `30 of 20 min` and an amber bar; + 31 min gives red.
- T4 -> AC-32.5, AC-32.6: 2 in progress, 11 ready to release, 5 to do give `2`, `11`, `5` and two rows in updated order; tapping the first opens its ticket; no tickets gives `Nothing in progress`.
- T5 -> AC-32.7: the stand-in records zero writes after load and a tap; a ticket titled `<b>x</b>` shows the tags as text.

## Contracts
Read only: `owl` (`date`, `focus`, `budget`, `startedAt`, `checkedAt`, `status`, `outcome`), `tickets` (`title`, `state`, `projectId`, `pr`, `updatedAt`), `projects` (name). No change to the declaration, capabilities or rules.

## Files likely to change
- The board page `index.html` (artifact in the personal profile's `board:`; source is outside git, as spec 011 set). Save the page before the change to `~/glue/backups/page-before-<YYYYMMDD>.html`. Build and check on a test copy of the artifact, then publish to the board.
- `specs/now-board/README.md`

## Docs and guides to update
- `docs/designs/REGISTER.md`: one row for the board's Now strip, pointing at `chosen-personal.png` until a screenshot of the built page replaces it.

## Default states
The strip is always shown and can't be collapsed. Loading: it appears with the rest of the board once the database has loaded; the existing "Couldn't load Glue" covers failure.

## Build notes (14 Dec 2026, Claude in lead mode)
- Published to the board as version `1797267098-8e63`. The page before the change is version `1796301294-f6eb` in the artifact's history; it is not in `~/glue/backups/`, because the build ran in a cloud session without the laptop folder.
- Placement: the strip is at the top of the Projects page at every width. Below 1000px the board opens on the Today tab, so a phone-only copy also sits at the top of Today, so that it is on the first screen (AC-32.1).
- The board now loads the `owl` collection (read only). No change to the declaration, capabilities or rules.
- Test copy: checked on a local copy of the page with a stand-in `window.claude` (T1–T5 in Playwright, screenshots at 390 and 1280px), not on a published test artifact, which would have had an empty database. The test script lives beside the page source, outside git, as spec 011 set for the page.
