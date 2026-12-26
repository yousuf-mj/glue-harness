# 034: personal details move from core to the profile

Glue ticket: glue-034-person-in-profile
Status: done
Approved: 2026-12-26 (owner, in chat)
Route: feature
Estimate: 5 min (estimate, like 022 (7 min), 030 (5 min) and 026 (4 min))
Measured: 6 min for 034 and 035 together, first to last build commit (034 is one commit) · 8 ACs · real run no
Ships in: glue-core, glue-personal and glue-work, next patch releases

## Scope
`me`, `owl`, `brain-dump` and `writing` stop naming a person, place or time zone. They read those from the active profile. On the personal setup that text lives in the owner's private Notion, on a page called `Glue profile`. The work setup keeps it in the work profile. Both behave as before.

## Out of scope
- `sign-off`, `journal`, `ui-design`, `fox`, `people`: a later round
- London time in `core/hooks/*.py`: only used with a `~/glue/` folder
- Rewriting git history, or making the repo private: the owner decided against it, 26 Dec 2026
- Moving the work setup's details to Notion: it is a separate Notion workspace, and the work setup stays on files
- Any new feature or new user (035)

## Design
None (no UI).

## Acceptance criteria
- AC-34.1 The `## Person`, `## Reading` and `## Voice` sections in Contracts exist on the Notion page `Glue profile` (under the owner's private **Glue** page) for personal, and in `profile-work` for work. `profile-personal` gains the key `notes.profile: <page link>`, and its Standing rules step fetches that page with `notes.rules`. If the fetch fails, it says `Glue profile not read: <error>` once and carries on with `me`'s defaults. Every existing section and key is unchanged.
- AC-34.2 These `me` bullets move word for word to `## Reading` on the Notion page and in `profile-work`: Literal and direct, One topic at a time, Challenge once, Easy to read, Suggestions are questions, Writing, Evidence over assumed expertise. Every other bullet stays in `me` word for word. `me` gains one line: apply the profile's `## Reading`; with none, use short chunks, summary first and one next step.
- AC-34.3 `core/skills/writing/voice/` is gone. The whole file moves to `## Voice` on the Notion page. The work profile's skill folder has it as `voice.md`, minus the "Evidence from my edits" section. `writing` reads the voice from the profile's `## Voice`: the rules themselves, or the file its `voice:` key names. New voice lines are saved there too. With no voice set, it says `✍️ No voice set: using the neutral tone` and carries on.
- AC-34.4 `writing` uses the profile's `spelling:` (UK when unset).
- AC-34.5 `owl` says "the user" in place of a name, uses the profile's `timezone:` in place of London time, writes the profile's `id:` in a focus record's `by`, and reads its epic names from the profile's `epics:`. With no `timezone:`, it uses the session's local time and says so once. Old records still read correctly.
- AC-34.6 Owl's section on how to communicate is headed "Clear by default" and names no condition. Its rules stay word for word, apart from names.
- AC-34.7 `brain-dump` loads `me` and the active profile first, and takes task owners from the dump or the profile's `people:`. It names no person or product.
- AC-34.8 `scripts/check-names.sh` fails when `me`, `owl`, `brain-dump` or `writing` contains a name or place from its new list (the owner's and partner's first names, their product, `London`). Examples in `owl` and `add-to-glue` use made-up people and epics.

## Tests
- T1 `scripts/test_profile-person.sh` (new): `profile-work` has the sections, keys and `voice.md`; `profile-personal` has `notes.profile`, the fetch step and the failure line (AC-34.1, 34.3)
- T2 same file: each bullet of a saved copy of today's `me` is found word for word in the new `me` or in `profile-work`'s `## Reading` (AC-34.2)
- T3 same file: grep checks for the no-voice line, `spelling:`, `timezone:`, `epics:`, `id:` and brain-dump's load step (AC-34.3 to 34.7)
- T4 `scripts/test_check-names.sh`: a listed name in an in-scope skill fails, and the repo passes (AC-34.6, 34.8)
- T5 manual, recorded in the PR: fetch the Notion page and compare it with the old `me` bullets and voice file, with none missing (AC-34.1 to 34.3)
- Existing: `test_profile-hooks.sh`, `test_glue-board.sh`, `test_glue-status.sh` and `test_owl-journal.sh` pass. `test_core-rename.sh` already has 2 failures on main (26 Dec 2026, in a cloud session): no new ones. Only an assertion that quotes a moved or renamed phrase, or lists the personal `## Glue` keys, may change, and the PR lists each one.

## Contracts
New profile sections, one `key: value` per line. A missing key counts as unset.

```
## Person
name: <what to call them>
id: <lowercase slug>
timezone: <IANA name>
spelling: UK | US | Australian
people: <comma-separated names they share work with>
epics: <comma-separated epic names>   (work profile only)

## Reading
<bullets: how they like replies>

## Voice
<the voice rules, or voice: <file> in a profile skill>
```

## Release order
Create the Notion page first and check it (T5). Then core and both profiles merge in one PR and update together. `me` and `writing` keep working if a profile is one version behind: they fall back as AC-34.2 and AC-34.3 say.

## Files likely to change
`core/skills/{me,owl,brain-dump,writing,add-to-glue}/SKILL.md`, `core/skills/owl/references/{playbook,inbox-todos}.md`, `core/skills/writing/voice/` (deleted), `profiles/{personal,work}/skills/profile-*/`, `scripts/check-names.sh`, `scripts/test_check-names.sh`, `scripts/test_profile-person.sh`

## Docs and guides to update
- `README.md`, Profiles: a table for the three new sections
- `GLOSSARY.md`: `me` is "how Glue talks to any user; personal preferences are in the profile"
- `docs/skill-status.md`: `me`, `owl`, `brain-dump`, `writing` notes
- `CHANGELOG.md`: a line naming spec 034
