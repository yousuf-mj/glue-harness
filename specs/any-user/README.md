# Specs: Glue for any user

## Summary
- Round 1 lets a second person use Owl, brain dump and writing from their own account, with tasks in their own Notion. The owner's personal and work setups keep working as they do now.
- Status: both approved 2026-12-26. The new person does 035's phone check before relying on it (owner, 26 Dec 2026: build first).

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [034](034-person-in-profile.md) | Personal details move from core to the profile | done | - | glue-core, glue-personal and glue-work, next patch |
| [035](035-starter-profile.md) | Lite profile: first-time setup, tasks in Notion, light mode | done | 034 | glue-core next minor, new glue-lite |

## Decisions
- Round 1 covers `me`, `owl`, `brain-dump`, `writing` and the parts of `add-to-glue` they use. Other skills come later (owner, 26 Dec 2026)
- A new person's profile lives in their own Notion, not in this public repo (owner, 26 Dec 2026)
- Two specs instead of one, so the owner's setup is proven unchanged before anything new is added (Claude, confirmed by the owner)
- Notion is the default place for profiles and tasks, unless the user chooses another. The owner's own details move there too (owner, 26 Dec 2026)
- Glue sets itself up the first time a new person uses it (owner, 26 Dec 2026)
- `glue-starter` is renamed `glue-lite` before anyone new installs it (owner, 26 Dec 2026)
- Next round, after the first trial: one profile plugin for everyone, with personal and work profiles and a choice of simple or full Glue (owner, 26 Dec 2026)
- The repo stays public (owner, 26 Dec 2026)
