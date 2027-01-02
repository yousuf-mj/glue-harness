# 036 · Process log and design retro

Status: waiting for the owner's approval (merging this PR approves it)
Route: feature

## Scope
Each epic gets one page that tells how the work got made, from discover to ready for build. Every stage adds its entry as it goes, and a design retro reads the page before any building starts.

## Why
Long chats get shortened and the story is lost: where ideas came from, what was dropped, what a review changed. The decision log and `status.md` hold results, not the story, and retro only ran after work shipped. Asked for by the owner on 2 Jan 2027, tried first on the TCG store.

## Out of scope
- The build. `orchestrate-build` already keeps a run file, debriefs and a status update
- Filling in old epics
- The work and lite profiles. The work profile has no `notes` key, so its logs are files in `<folder>/process/`. Lite's light mode doesn't run these stages

## Acceptance criteria
- AC-36.1 `add-to-glue`'s Notes rule names the process log's target, its entry format, who writes it and when
- AC-36.2 With `notes: notion` and no `notes.process`, a stage says `Process log not set up` once and carries on
- AC-36.3 `sign-off` writes the stage's entry before it signs off a stage from discover to write-spec, and `fox` recommends the design retro after an epic's last spec or an approved build plan
- AC-36.4 `retro` has a design retro that reads the process log first, needs no build, and closes the page
- AC-36.5 Quick work is skipped unless its epic already has a page
- AC-36.6 The personal profile names the Notion data source

## Tests
- T1 → AC-36.6: `scripts/test_profile-hooks.sh` T5 holds the new key
- Manual, on the TCG store: the page holds discover to ux-design; ui-design and write-spec add their entries; the design retro runs from it
