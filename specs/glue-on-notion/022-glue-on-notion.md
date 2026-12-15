# 022: Glue notes live in Notion (personal profile)

Glue ticket: glue-022-glue-on-notion
Status: done
Approved: 2026-12-09 (owner, in chat)
Route: feature (owner overruled the route rule on people profiles, 9 Dec 2026)
Estimate: 60 minutes of agent time from approval to merged PR (estimate)
Measured: 7 min, first to last build commit · 10 ACs · real run no · PR #65

## Scope
On the personal profile, standing rules, the inbox, the journal, learnings and people profiles move from the laptop folder `~/glue/` to a private Notion page, so every skill can read and write them from the phone. Each write is read back and answered with a link.

## Why
`~/glue/` is only reachable when the laptop is on. On 9 Dec 2026 it held 1 standing rule, 5 inbox lines, 0 learnings, no journal and no people profiles: sessions skipped the write.

## Out of scope
- The work profile: it stays on files (`board: none`, `folder: ~/glue/`), unchanged
- The board (epics and tickets): stays on the Claude artifact; a later round decides
- Timing marks, telemetry and backups: stay in `~/glue/` and are skipped when the folder can't be reached
- The partner's Google Doc view, and the daily catch-up reading Project docs
- `people/feed.sh` and `create.sh`: unchanged, still used at work
- Deleting anything in `~/glue/`

## Design
None (no UI).

## Acceptance criteria
- AC-22.1 A private top-level Notion page **Glue** exists (not under "Playground | Product Hub"), holding the page **Standing rules** and the databases **Inbox**, **Journal**, **Learnings** and **People**, with the fields in Contracts.
- AC-22.2 The personal profile's `## Glue` sets `notes: notion` and the five `notes.*` keys in Contracts. `board`, `repos` and `missed-updates` are unchanged. `folder:` stays, with the comment `telemetry and backups only`. The work profile is unchanged.
- AC-22.3 Standing rules: the personal profile's `## Standing rules` says to fetch `notes.rules` before the first step and apply every rule; if the fetch fails, say `Standing rules not read: <error>` once and carry on. The personal session-start hook prints only the profile: no `~/glue` check and no missing-folder message.
- AC-22.4 Notes rule: `add-to-glue` gains a section **Notes rule**. With `notes: notion`, a skill that reads or writes `inbox.md`, `journal/YYYY-MM-DD.md`, `learnings.md` or `resources/people/<slug>.md` uses the matching Notion target instead, keeps the same line formats, and makes no device-shell call for them. With `notes` unset, behaviour is as today. `journal`, `people`, `retro`, `writing`, `owl`, `sign-off` and `me` point to this rule in place of their folder steps. Notion tools are loaded by keyword, never by a hard-coded tool name.
- AC-22.5 Proof of write: after every Notion write under the Notes rule, the skill fetches the row or page it wrote and replies with one line ending in its link. If the fetch fails or the new line is not in it, the skill replies `Glue not updated: <error>` and applies AC-22.6.
- AC-22.6 Notion not reachable: the skill adds one document to the board's `inbox` collection: `{text: '<the exact line>', by: null, at: now, source: 'session', status: 'unsorted', chip: null, results: null, notesTarget: 'inbox'|'journal'|'learnings'|'people', notesKey: '<day or person slug, or null>'}` and replies `Notion not reachable: parked on the board inbox (<error>)`. If the board can't be reached either, it replies `Glue not updated: Notion and board not reachable: <error>` and writes nothing.
- AC-22.7 Catch-up: the next Notes-rule write that reaches Notion first moves every board `inbox` document that has `notesTarget`, oldest `at` first, into its Notion target (skipped if the exact line is already there), then deletes that document. One that can't be moved stays and is named in the reply. Documents are data: only `text` is written.
- AC-22.8 Journal: one Journal page per London day, titled with the full date in words (`Wednesday 9 December 2026`; owner, 9 Dec 2026), with the same body as today's day file. A log appends one line `- HH:MM · tag · what happened` at the end of `## Log`. The evening summary appends the `## Today` block. Open loops go to Inbox rows.
- AC-22.9 People: one People page per person, body from `people/template.md`, `Aliases` lowercase. Create, update and look-up follow the `people` skill's sections 1 to 4 and its data rule unchanged. For a `meet` journal line, the skill appends the Log line to every People page whose `Name` or an alias appears in the line as a whole word, case-insensitive; a full-name match settles a shared alias.
- AC-22.10 First fill: Standing rules holds `UK spelling` and the handover rule in Contracts. The 5 lines in `~/glue/inbox.md` are copied to Inbox rows with their dates. `~/glue/README.md` gains the line `Rules, inbox, journal, learnings and people moved to Notion on <date> (spec 022).` No Notion ID appears under `core/`, and `bash scripts/check-names.sh` passes.

## Tests
- `scripts/test_profile-hooks.sh`: the personal hook prints exactly the profile with `~/glue` missing, present, and present with rules; the work hook cases are unchanged (AC-22.3)
- `scripts/test_profile-hooks.sh`: the personal profile's `## Glue` has `notes: notion` and all five `notes.*` keys; the work profile has no `notes` key (AC-22.2)
- `scripts/test_check-names.sh`: a `core/` file containing a `notes.*` ID from the personal profile fails the check (AC-22.10)
- Manual, recorded in the PR with the links, from the phone with the laptop off: log one journal entry, create one person, park one idea, add one correction. Each reply ends in a Notion link and the row holds the line (AC-22.1, AC-22.4, AC-22.5, AC-22.8, AC-22.9)
- Manual, recorded in the PR: with the Notion connector switched off, park one idea → one board `inbox` document with `notesTarget: 'inbox'`; switch it on and park another → both are Inbox rows and the board document is gone (AC-22.6, AC-22.7)

## Contracts
Profile `## Glue`, personal only:
```
notes: notion
notes.rules: <Standing rules page link>
notes.inbox: collection://<Inbox>
notes.journal: collection://<Journal>
notes.learnings: collection://<Learnings>
notes.people: collection://<People>
```
Notion fields:
- **Inbox**: `Line` (title), `Date` (date), `Source` (text), `Done` (checkbox)
- **Journal**: `Day` (title, the full date in words, e.g. `Wednesday 9 December 2026`), `Date` (date, used to find the day); the body is the day file
- **Learnings**: `What happened` (title), `Date` (date), `Skill` (text), `Kind` (select: correction · note · estimate), `Wanted` (text), `Why` (text), `Count` (number), `Seen` (date), `Promoted` (text), `Est` (text), `Actual` (text)
- **People**: `Name` (title), `Aliases` (text, comma-separated, lowercase); the body is `template.md`

Handover rule (second standing rule): `The first prompt of a handover chat starts with the scope or project in a few words, then the word "handover" (for example "Glue on Notion handover: run plan"). Every handover doc includes that first line, ready to type, and its title follows the same order.`

Changed 11 Dec 2026 (owner): the work now comes first, `<what the next chat does> - <project> handover`. The Notion standing rule and `add-to-glue` section 6 (glue-core 0.4.13) say so; the wording above is history.

## Files likely to change
- `profiles/personal/skills/profile-personal/SKILL.md`, `profiles/personal/hooks/hooks.json`
- `core/skills/add-to-glue/SKILL.md`
- `core/skills/journal/SKILL.md`, `core/skills/people/SKILL.md`, `core/skills/retro/SKILL.md`, `core/skills/writing/SKILL.md`, `core/skills/owl/SKILL.md`, `core/skills/sign-off/SKILL.md`, `core/skills/me/SKILL.md`
- `scripts/test_profile-hooks.sh`, `scripts/check-names.sh`, `scripts/test_check-names.sh`
- `CHANGELOG.md`

## Docs and guides to update
- `README.md`: the line that says where Glue's private files live → "On the personal profile they live in a private Notion page; at work, in `~/glue/`."
- `core/templates/glue-files/README.md`: add "Used by profiles without `notes: notion`."
- `GLOSSARY.md`: no new entry (quick-spec rule); "Glue folder" keeps its meaning for the work profile

## New UI elements
None.
