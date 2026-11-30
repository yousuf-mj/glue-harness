# Specs: Glue revamp round 1 (rename and storage)

## Summary
- Seven specs take Glue from game words to Project / Epic / Ticket, and from a board written into the skills to a board named by the profile.
- 007–009 ship first as 0.1.14 under the old names: they stop work notes reaching the personal board and add the `~/glue/` folder.
- 010–013 are the rename itself: the data migration, the board page, the core rename (0.2.0) and release day.
- Status: drafts, waiting for review and your sign-off.

Design: [docs/designs/glue-revamp-plan/design.md](../../docs/designs/glue-revamp-plan/design.md) · Wording: [docs/designs/glue-revamp-wording.md](../../docs/designs/glue-revamp-wording.md) · Decisions: [docs/decisions/glue-revamp.md](../../docs/decisions/glue-revamp.md)

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [007](007-board-from-profile.md) | Board address from the profile | draft | none | 0.1.14 |
| [008](008-owl-without-board.md) | Owl without a board | draft | 007 | 0.1.14 |
| [009](009-glue-folder.md) | Glue folder template | draft | none | 0.1.14 |
| [010](010-migration-runbook.md) | Board migration runbook | draft | 009 | release day |
| [011](011-board-page.md) | Board page on the new names | draft | 010 | release day |
| [012](012-core-rename.md) | Core rename to Glue (0.2.0) | draft | 007, 008 | 0.2.0 |
| [013](013-release-day.md) | Release day | draft | 010, 011, 012 | release day |

Build order: 007 and 009 (in parallel) → 008 → release 0.1.14 → 010 → 011 and 012 (in parallel) → 013.

## Decisions
- Slice list as above, with 008 split from 007 and release day as its own spec (by you)
- Updating the round 2 design doc to the new names is a Glue ticket, not a spec (agent recommendation, confirmed by you)

## Your actions
- [ ] Choose wording rows 11–25 (blocks approval of 007–010 and 012)
- [ ] Approve the specs (blocks build)
