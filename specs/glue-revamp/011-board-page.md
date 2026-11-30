Glue quest: glue-011-board-page
# 011 · Board page on the new names

Status: approved
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.6 page labels, 5)
Depends on: 010 (`page-before.html` captured; runbook rehearsed)
Ships in: the board artifact, published on release day (spec 013 step 4); built and checked on the test copy only

## Summary
- The board reads Project / Epic / Ticket and shows plain statuses: Backlog, To do, In progress, Ready to release, Done, Won't do.
- Everything the page writes uses the new names, so old words can't come back.
- The board is titled "Glue".
- No new features: Christine's round 2 work comes later.
- Status: signed off 2026-11-30.

## Scope
A new version of the board page, built from `page-before.html`, that reads and writes only the new collections, fields and values, with the chosen labels. Built and checked on the test copy; published only on release day.

## Possible extra scope
If spec 010's rehearsal records that the declaration or the rules name collections, this spec also builds an interim page: `page-before` with its declaration and rules naming both old and new collections, kept as `~/glue/backups/page-interim-<YYYYMMDD>.html`, published by spec 013 before the runbook.

## Out of scope
- Round 2 features: answering questions, pictures, offline answers, catch-up Finish, access rules
- Visual redesign beyond swapping words

## Behaviour
- **Reading.** Given the migrated data, when the page opens, then it lists projects from `projects`, epics from `epics`, tickets from `tickets`, the inbox from `inbox`, PRs from `pullRequests`, and the catch-up from `catchups/current`.
- **Labels.** Statuses show as "Backlog" (wording #1), "To do" (#2), "In progress" (#3), "Ready to release" (#4), "Done" (#5), "Won't do" (#6); the `readyFor: build` chip as "Ready to build" (#7); levels as "Project / Epic / Ticket" (#8); sections as "Inbox / Pull requests / Catch-up" (#9); fields as "Assignees / Docs / Stages done / Name" (#10).
- **Moving a ticket.** When a person moves a ticket (drag on laptop, Move button on phone), then the page writes `state` with a new value and `movedBy.from`/`movedBy.to` with new values; Undo writes new values too.
- **Forward-only.** The page offers only moves allowed by `backlog < todo < in_progress < ready_to_release < done`, plus `wont_do`, as today's page does with the old order.
- **Inbox and people.** Sorting an inbox item writes to `inbox`; editing a person writes `displayName`.
- **Title.** The page's `<title>` and heading say "Glue".
- **Old words.** No screen shows realm, saga, quest, rumour, onquest, campfire, dumps, scroll, hero or forge.

## Contracts
- Collections read and written: `projects`, `epics`, `tickets`, `asks`, `inbox`, `catchups`, `pullRequests`, `owl`, `people`. Never `realms`, `sagas`, `quests`, `dumps`, `campfires`, `forge`.
- Field names: as the design's Appendix.
- The database declaration and capabilities stay as captured in spec 010 (`db`, `mcp`, `user`), with collection names updated if the declaration names any.

## Error and edge cases
- A document with an old status value (a writer slipped through) is shown by one map, `OLD_STATUS` in the page code: `rumour`→Backlog, `planning`→To do, `onquest`→In progress, `ready`→In progress, `abandoned`→Won't do. The page logs `old value: <value>` to the console and never writes the old value back.
- Database doesn't load: the existing "Couldn't load Glue" with Try again, as today.

## Acceptance criteria
- AC-11.1 Every label in Behaviour shows exactly as the chosen wording, rows 1–10.
- AC-11.2 Outside the `OLD_STATUS` map, a search of the page source finds none of the collection names `realms`, `sagas`, `quests`, `dumps`, `campfires`, `forge`, nor the values `rumour`, `planning`, `onquest`, `abandoned`, nor `heroIds`, `heroName`, `scrolls`, `trail`.
- AC-11.3 Moving a ticket and Undo write only new `state` and `movedBy` values.
- AC-11.4 On the migrated test copy, every existing project, epic, ticket, inbox item and PR list loads without errors, on laptop width (1280 px) and phone width (390 px).
- AC-11.5 Title and heading say "Glue".

## Test cases
| Layer | What | New tests |
|---|---|---|
| Source search | old names absent | T1 |
| Test copy, by hand | labels, moves, loading, two widths | T2–T3 |

- T1 → AC-11.2: `grep -n -w -E "realms|sagas|quests|dumps|campfires|forge|rumour|planning|onquest|abandoned|heroIds|heroName|scrolls|trail" page-after.html` returns only the `OLD_STATUS` lines.
- T2 → AC-11.1, AC-11.4, AC-11.5: open the test copy at 1280 px and 390 px; check each label and that every list loads.
- T3 → AC-11.3: move a ticket from To do to In progress, Undo; read the ticket with `db_get` and check `state` and `movedBy`.

## Files likely to change
- The board artifact's `index.html`, published by spec 013. The built file is kept as `~/glue/backups/page-after-<YYYYMMDD>.html` (never in git, because the page holds board details).

## Decisions
- Labels: wording rows 1–10 (by you)
- Built from the captured page, only words and names change (by you: no round 2 features this round)

## Your actions
Nothing to action. Approved 2026-11-30.
