# Specs: Glue for any user

## Summary
- Round 1 lets a second person use Owl, brain dump and writing from their own account, with tasks in their own Notion. The owner's personal and work setups keep working as they do now.
- Status: both drafts, waiting for the owner's approval.

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [034](034-person-in-profile.md) | Personal details move from core to the profile | draft | - | glue-core, glue-personal and glue-work, next patch |
| [035](035-starter-profile.md) | Starter profile: setup questions, tasks in Notion, light mode | draft | 034 and the phone check in 035 | glue-core next minor, new glue-starter |

## Decisions
- Round 1 covers `me`, `owl`, `brain-dump`, `writing` and the parts of `add-to-glue` they use. Other skills come later (owner, 26 Dec 2026)
- A new person's profile lives in their own Notion, not in this public repo (owner, 26 Dec 2026)
- Two specs instead of one, so the owner's setup is proven unchanged before anything new is added (Claude, for the owner to confirm)
