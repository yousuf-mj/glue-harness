# Decision log: Glue revamp

## Standing rules
- UK spelling (from elephant-plan, 2026-11-30)
- "Glue" names the whole system: plugins, skills, board and folder (from elephant-plan, 2026-11-30)
- Plain Jira-style words (Project / Epic / Ticket); no themed or whimsical wording, stored data included (from elephant-plan, 2026-11-30)
- Core skills never name a board, Notion source or personal repo; the profile says where Glue lives (from elephant-plan, 2026-11-30)
- Work context never reaches the personal board (from elephant-plan, 2026-11-30)

## Entries

### 2026-11-30 · elephant-plan · approved
Session: claude.ai chat in the Playground app Project
Decisions:
- Rename the whole system to Glue; plugins become glue-core, glue-personal, glue-work: the harness and the board are one thing (by you)
- Remove gamification and rename stored data fully to Project / Epic / Ticket: Christine knows Jira, and a future work board can share the model (by you)
- Journal, people and standing rules stay in ~/glue/ on the PC: speed, and they need no visibility (by you)
- Work profile stays local files, board: none (by you)
- Round 1 is rename and storage; Christine's features move to round 2: she isn't using the board yet (by you)
- Rename in place with a checked backup, not copy-then-switch: nobody else uses the board yet (by you)
- asks, owl and people are updated in place and never deleted (by you)
- Owl at work keeps focus and sweep records as files in ~/glue/ (by you)
- Personal plugins are installed and removed on claude.ai, where they sync from (agent recommendation, confirmed by you)
- All second-round review majors applied before write-spec (by you)
Corrections:
- Agent proposed: move journal, people and standing rules onto the board. You changed it to: keep them in ~/glue/ on the PC. Why: faster, and no one else needs to see them. Type: one-off
- Agent proposed: keep stored names and translate in one place. You changed it to: full rename. Why: the work profile may get a board later. Type: one-off
- Agent proposed: "Quest board" as the board's name. You changed it to: no gamification; everything is Glue. Why: keep it simple. Type: rule
- Agent proposed: Project / Feature / Task. You changed it to: Project / Epic / Ticket. Why: Christine knows Jira, more useful. Type: rule
- Agent proposed: copy the data, then switch. You changed it to: rename in place. Why: Christine isn't using the board. Type: one-off
Wording: rows 1–10 chosen (docs/designs/glue-revamp-wording.md)
Reviews: goldfish doc review, 2 rounds (Comprehension, Critic, Readiness); round 1 3 blockers, round 2 4 blockers, all fixed
Still open: none

### 2026-11-30 · write-spec · approved
Session: claude.ai chat in the Playground app Project
Decisions:
- Seven specs, 007–013; 008 (Owl) split from 007; release day as its own spec; round 2 doc rename is a Glue ticket (by you)
- 0.1.14 ships from a `release/0.1.14` branch in one release PR; merging to main is releasing (by you, from review)
- 012's PR stays open until release day step 6; 013's files merge first (by you, from review)
- Backup and restore checked by a script, field by field; captures and backups never in git (by you, from review)
- Rollback on claude.ai reverts 012 and bumps `harness-*` to 0.1.15 (by you, from review)
- Personal release steps never touch the work claude.ai account (by you, from review)
Corrections:
- Agent proposed: keep the board address change and Owl in one slice. Final: split into 007 and 008. Why: size. Type: one-off
Wording: rows 11–29 chosen, all option A (docs/designs/glue-revamp-wording.md)
Reviews: goldfish doc review, 2 rounds (docs/reviews/2026-11-30-glue-revamp-specs.md)
Still open: none
