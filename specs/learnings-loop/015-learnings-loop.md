# 015: Learnings that improve the skills

Status: done
Route: feature

## Scope
The writing skill reads recent `writing` learnings before drafting or reviewing and applies them. A repeated correction bumps the existing line's count instead of adding a duplicate. Retro proposes each learning seen twice or more as a concrete skill edit, applied only after a yes.

## Out of scope
- Reading learnings in any skill other than `writing`
- Editing a skill from a learning without an explicit yes, or from any skill other than `retro`
- Promoting learnings to standing rules (unchanged)
- A script or hook for learnings: all behaviour is skill text
- Committing `learnings.md`: it stays in `~/glue/` and never goes to GitHub

## Design
None (no UI).

## Learning line format
`- YYYY-MM-DD | <skill> | correction|note|estimate | <what happened> → <what I wanted> | why: <reason> | count: <n>[ | seen: YYYY-MM-DD, YYYY-MM-DD][ | promoted: YYYY-MM-DD]`
- The leading date is the first time. `seen:` lists every date, first included, once `count` is 2 or more.
- A line's latest date is the last `seen:` date, or the leading date when there is no `seen:`.

## Acceptance criteria
- AC-15.1 Writing, new step 0b: before drafting or reviewing, it reads `<Glue folder>/learnings.md` (folder from the active profile's `## Glue`), takes the 10 lines with skill `writing` that have the latest dates, and applies the ones that fit this piece.
- AC-15.2 It says one line naming only the applied learnings by short label: `📚 Applied <n> learnings: <label>, <label>, …`. Lines that don't fit (for example a doc-only rule on a Slack message) are not listed. If none fit: `📚 No learnings applied`.
- AC-15.3 If `learnings.md` is missing, has no `writing` lines, or the folder can't be reached: one line `📚 Learnings not read: <reason>`, then the skill carries on.
- AC-15.4 Writing step 8 and the README learning-line rule: before adding a correction, check for a line with the same skill and the same "what I wanted" (the situation can differ). If found, add 1 to `count` and append today's date to `seen:` (creating `seen: <leading date>, <today>` if absent) instead of adding a line.
- AC-15.5 Retro, new step in section 1: read `learnings.md` and list lines with `count` ≥ 2 and no `promoted:`. Each becomes one proposal in section 4: the rule, the skill file and section it goes in, and why (with the count).
- AC-15.6 Retro applies a learning edit only after the user's explicit yes for that edit. The edit goes in the retro PR, and the learning line gets `| promoted: YYYY-MM-DD`. Without a yes, nothing is edited or marked. Retro states it never edits a skill from learnings automatically.
- AC-15.7 `GLOSSARY.md` Promotion reads: learning → standing rule or skill edit; standing rule → core change; each needs the user's yes.
- AC-15.8 One-off merge (build step, not skill text): the build shows the user the merged line for the 2026-11-30 "layout only" and 2026-12-01 "run writing step 1" corrections (`count: 2 | seen: 2026-11-30, 2026-12-01`), and writes it to `~/glue/learnings.md` only after a yes.

## Tests
No automated tests: every change is skill text. Manual, recorded in the PR:
- Draft a Slack message and a how-to with the writing skill: the `📚` line lists only the fitting learnings (AC-15.1, AC-15.2)
- Rename `learnings.md` temporarily: `📚 Learnings not read` appears and the draft carries on (AC-15.3)
- Repeat a known correction in a scratch copy of `learnings.md`: count and `seen:` change, no new line (AC-15.4)
- Run retro step 1 against the merged file: the merged line is proposed; answering no leaves skill and line unchanged (AC-15.5, AC-15.6)
- AC-15.7 and AC-15.8 are checked by reading the diff and the chat.

## Contracts
Learning line gains optional `seen:` and `promoted:` fields (format above). Existing lines stay valid.

## Files likely to change
- `core/skills/writing/SKILL.md` (step 0b, step 8, version 0.3.0)
- `core/skills/retro/SKILL.md` (sections 1 and 4; the "skill save card" line applies to everything except learning edits, which go in the PR)
- `core/templates/glue-files/README.md` (learning line)
- `GLOSSARY.md` (Promotion)
- `core/.claude-plugin/plugin.json` (0.1.17), `CHANGELOG.md`

## Docs and guides to update
- `GLOSSARY.md` Promotion line, as in AC-15.7
- `core/templates/glue-files/README.md` learning line, as in the format above

## Build corrections
- 4 Dec 2026 (Route: feature, in scope): main merged the Glue rename (spec 012) first, so this ships as glue-core 0.2.1, not core 0.1.17. `scripts/test_core-rename.sh` T3 now accepts glue-core 0.2.0 or later, so later version bumps pass.
