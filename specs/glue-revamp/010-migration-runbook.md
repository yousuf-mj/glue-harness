Glue quest: glue-010-migration-runbook
# 010 · Board migration runbook

Status: draft
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.6, 3.8, Appendix)
Depends on: 009 (`backups/` in the template)
Ships in: repo only (run on release day, spec 013)

## Summary
- A runbook any Claude session can follow to rename the board's data to Project / Epic / Ticket, safely.
- It takes a checked backup first and refuses to run without one.
- `asks`, `owl` and `people` are updated in place and never deleted.
- It is rehearsed end to end on a throwaway copy, including a stop halfway and a restore.
- Status: waiting for your sign-off.

## Scope
`core/migrations/2026-12-rename.md`: preconditions, backup, rename, update in place, verify, restore. Plus the captured page code and rules, and a rehearsal on a test copy.

## Out of scope
- Running it on the real board (spec 013)
- The new page (spec 011)

## Behaviour
- **Capture.** Before the first run, the session saves the board's `index.html` (via the artifact's `read_file`, in parts) to `core/migrations/2026-12-rename/page-before.html` and its database rules (`db_rules_get`) to `core/migrations/2026-12-rename/rules-before.json`.
- **Declaration check.** Given the rules or the page's database declaration name collections, then the runbook says to publish a page version declaring old and new names before step 2, and stops until that's done.
- **Backup.** Given no completed backup for the board slug, when step 1 runs, then it creates `~/glue/backups/` if missing, writes `board-<slug8>-before-rename-<YYYYMMDD-HHMM>.json.tmp`, re-reads it, compares per-collection counts and every document's `version` with a fresh read, and renames it to `.json`. On a mismatch it deletes the `.tmp` and stops with `Backup check failed: <collection> <expected> vs <found>. Nothing was renamed.` (wording #20).
- **Refuse without backup.** Given no completed backup newer than the time the operator gives for clearing parked updates, step 2 stops with `No checked backup for this board. Run step 1 first.` (wording #21).
- **Rename (moved collections).** For each document in `realms`, `sagas`, `quests`, `dumps`, `forge`, `campfires`: new collection lacks the id → write it with the Appendix map, then delete the old one. New collection has it and the old document's `version` equals the backup's → delete the old one. New collection has it and the old document changed → don't delete; collect it.
- **Changed documents.** If any were collected, stop with `Stopped: <n> documents changed after the backup:` (wording #22) and a list of `collection/id`.
- **Update in place.** For `asks`, `owl`, `people`: merge only the Appendix's field changes with `ifVersion`; on conflict re-read and retry once; skip documents already in the new form. Never delete.
- **Verify.** Run every check in Contracts. Print `Verify passed` (wording #23) or `Verify failed: <check>` (wording #24) per failing check.
- **Restore.** Export the current board as `board-<slug8>-before-restore-<…>.json`; list documents newer than or missing from the backup; delete documents in `projects`, `epics`, `tickets`, `inbox`, `pullRequests`, `catchups`; write each backup document back to its old collection; merge old field values back into `asks`, `owl`, `people`; reverse-map and write the newer documents.
- **Rehearsal.** On a throwaway artifact that publishes `page-before.html`: load the real board's backup, run steps 1–4, stop the rename halfway once and re-run, then restore and confirm the copy matches the backup.

## Contracts
- Backup file: `{"slug": "<slug>", "takenAt": "<ISO>", "collections": {"<name>": [{"id", "data", "version"}]}}`.
- Field map: the design's Appendix, copied into the runbook as a table, including: `ready` by `pr.state` (`merged` → `ready_to_release`, `open` → `in_progress`, none → `todo` + `readyFor: build`); `movedBy.from`/`to` by the status table; `asks.blocks.kind`; owl `focus-*` `questId`→`ticketId`, `sagaId`→`epicId`; `sweep-latest` `stale[].kind` and `finishFirst[].state`; `people.heroName`→`displayName`; `forge` `realmIds`→`projectIds` and `open[]`/`merged[]` `questId`→`ticketId`.
- Verify checks: (1) the six moved collections are empty; (2) `asks`, `owl`, `people` counts equal the backup; (3) each new collection's count equals its old collection's backup count; (4) every id field listed in the Appendix resolves (null allowed); (5) no `state`, `kind`, `movedBy.from`, `movedBy.to`, `finishFirst[].state` value and no field name uses an old word.

## Error and edge cases
- A write is refused by a database rule: stop, print the refusal, change nothing else.
- The PC isn't linked (backup can't be written): stop before step 1 with `Glue folder not reachable` (wording #16).
- A re-run after restore: step 1 takes a new backup (the old one is older than the parked-updates time).

## Acceptance criteria
- AC-10.1 `core/migrations/2026-12-rename.md` exists with sections: Before the first run, 1 Backup, 2 Rename, 3 Update in place, 4 Verify, Restore, Rehearsal, Field map.
- AC-10.2 `page-before.html` and `rules-before.json` are committed next to the runbook.
- AC-10.3 The backup is written as `.tmp`, checked, then renamed; a mismatch deletes it and stops with wording #20.
- AC-10.4 Step 2 refuses without a checked backup for this slug newer than the given time (wording #21).
- AC-10.5 The three rename cases behave as in Behaviour; changed documents stop the run (wording #22) and are never deleted.
- AC-10.6 `asks`, `owl`, `people` are never deleted by any step, including restore.
- AC-10.7 Verify runs all five checks and reports each failure (wording #23, #24).
- AC-10.8 The rehearsal ran on a test copy: halfway stop and re-run finished cleanly, verify passed, restore matched the backup. Results recorded in `core/migrations/2026-12-rename/rehearsal.md`.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Rehearsal on test copy | the whole runbook | T1–T4 |

- T1 → AC-10.3: corrupt the `.tmp` before the check (delete one document line). Expect wording #20 and no `.json`.
- T2 → AC-10.4, AC-10.5: run step 2 with no backup (refused); then with a backup, stop after 3 documents, re-run (no duplicates); edit an old document, re-run (stopped, listed).
- T3 → AC-10.6, AC-10.7: after a full run, verify passes and `asks`/`owl`/`people` counts are unchanged.
- T4 → AC-10.8: restore, then compare the copy with the backup document by document.

## Files likely to change
- `core/migrations/2026-12-rename.md`, `core/migrations/2026-12-rename/page-before.html`, `core/migrations/2026-12-rename/rules-before.json`, `core/migrations/2026-12-rename/rehearsal.md` (all new)
- `scripts/check-names.allow` (allow `core/migrations/`)

## Non-functional
- Writes go in batches of at most 50 ops per call, waiting 2 seconds between calls (database tool limits).

## Decisions
- Rename in place with a checked backup; `asks`, `owl`, `people` never deleted (by you)
- Runbook in `core/migrations/` so it ships with core (agent recommendation, not yet confirmed)

## Your actions
- [ ] Choose wording rows 20–24
- [ ] Approve this spec (blocks build)
