# Specs: Glue revamp round 1 (rename and storage)

## Summary
- Seven specs take Glue from game words to Project / Epic / Ticket, and from a board written into the skills to a board named by the profile.
- 007–009 ship first as 0.1.14 under the old names: they stop work notes reaching the personal board and add the `~/glue/` folder.
- 010–013 are the rename itself: the data migration, the board page, the core rename (0.2.0) and release day.
- Status: approved 2026-11-30 (goldfish review, 2 rounds).

Design: [docs/designs/glue-revamp-plan/design.md](../../docs/designs/glue-revamp-plan/design.md) · Wording: [docs/designs/glue-revamp-wording.md](../../docs/designs/glue-revamp-wording.md) · Decisions: [docs/decisions/glue-revamp.md](../../docs/decisions/glue-revamp.md)

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [007](007-board-from-profile.md) | Board address from the profile | done | none | 0.1.14 |
| [008](008-owl-without-board.md) | Owl without a board | done | 007 | 0.1.14 |
| [009](009-glue-folder.md) | Glue folder template | done | none | 0.1.14 |
| [010](010-migration-runbook.md) | Board migration runbook | in-progress | 009 | release day |
| [011](011-board-page.md) | Board page on the new names | approved | 010 | release day |
| [012](012-core-rename.md) | Core rename to Glue (0.2.0) | done (PR open until 013 step 6) | 007, 008 | 0.2.0 |
| [013](013-release-day.md) | Release day | in-progress | 010, 011, 012 | release day |

## Releasing
For this round, **merging to main is releasing**: the personal setup syncs from main on claude.ai, and the work PC updates at session start.
- **0.1.14:** 007, 008 and 009 merge into the branch `release/0.1.14`, not main. One release PR then merges it to main with all three versions bumped (`harness-core` 0.1.14, `harness-personal` 0.1.1, `harness-work` 0.1.6), so profiles and core arrive together. Follow `docs/release/0.1.14.md` (from 009).
- **Release day:** 010 and 011 merge to main any time (the runbook and its tests; the page is kept outside git and published only on the day). 013's files merge before 012. 012's PR stays open until 013 step 6.

Build order: 007 and 009 (in parallel) → 008 → release 0.1.14 → 010 → 011 and 012 (in parallel; 012 not merged) → 013 → release day.

## Decisions
- Slice list as above, with 008 split from 007 and release day as its own spec (by you)
- Updating the round 2 design doc to the new names is a Glue ticket, not a spec (agent recommendation, confirmed by you)

## Your actions
Nothing to action. Approved 2026-11-30; build in the order above.
