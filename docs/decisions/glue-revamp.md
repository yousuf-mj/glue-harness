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
