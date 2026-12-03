Glue quest: glue-010-migration-runbook
# 010 · Board migration runbook

Status: in-progress
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.6, 3.8, Appendix)
Depends on: 009 (`backups/` in the template)
Ships in: merges to main with the 0.1.14 release or later; run on release day (spec 013)

## Summary
- A runbook any Claude session can follow to rename the board's data to Project / Epic / Ticket, safely.
- A script checks the backup's content, not just its counts, before anything is deleted.
- `asks`, `owl` and `people` are updated in place and never deleted.
- Restore puts the board back exactly, keeping any real work done after the migration.
- Status: signed off 2026-11-30.

## Scope
`core/migrations/2026-12-rename.md` (the runbook) and `core/migrations/2026-12-rename.py` (the map and checks), plus a rehearsal on a throwaway copy. Captured page code, rules, backups and rehearsal data stay in `~/glue/backups/`, never in git.

## Out of scope
- Running it on the real board (spec 013)
- The new page (spec 011)

## Behaviour
- **Capture.** Before the first run, the session saves the board's `index.html` (artifact `read_file`, in parts) to `~/glue/backups/page-before-<YYYYMMDD>.html`, its database rules (`db_rules_get`) to `rules-before-<YYYYMMDD>.json`, and its declaration (`read_declaration`) to `declaration-before-<YYYYMMDD>.json`.
- **Collections.** The runbook lists every collection with `db_usage` or by probing each name in the page's code. If any collection is not in the field map, it stops with `Stopped: collection <name> isn't in the field map.` (wording #28).
- **Declaration check.** If the declaration or rules name collections, the runbook stops with `Stopped: the page declares collections. Publish the interim page first.` (wording #29). (Checked 2026-11-30: the declaration's `db` is `{}`. The rules are checked during this spec's rehearsal, and the result recorded in the rehearsal file. If either names collections, the interim page is added to spec 011 before 013 starts.)
- **Start guard.** Step 1 refuses when any new collection (`projects`, `epics`, `tickets`, `inbox`, `pullRequests`, `catchups`) already has documents: a stopped run resumes from step 2 with its original backup instead.
- **Backup.** Given no `before-rename` backup for this slug taken after the operator's parked-updates time (`--cleared-at`), step 1: creates `~/glue/backups/` if missing; reads every document; writes each document's `data` to the file exactly as the tool returned it (no retyping: the session saves the tool result to the file, or uses the board page's own export if it has one) and records each document's byte length; writes `board-<slug8>-before-rename-<YYYYMMDD-HHMM>.json.tmp`; re-reads the board into `…fresh.json.tmp`; runs `python3 2026-12-rename.py check-backup <tmp> <fresh>`, which compares every document's `id`, `version`, byte length and `data` field by field, and for every document with a text field over 500 characters, against a separate `db_get` of that one document; on success renames the backup to `.json` and deletes the fresh file. On a difference it deletes both and stops with `Backup check failed: <collection> <expected> vs <found>. Nothing was renamed.` (wording #20), where expected and found name the document id and field that differ.
- **Refuse without backup.** `python3 2026-12-rename.py check-ready <backup-dir> <slug> --cleared-at <ISO time>` exits 0 or prints wording #21 and exits 1. Step 2 runs it first and accepts only a `before-rename` file for this slug whose `takenAt` is after `--cleared-at`; otherwise `No checked backup for this board. Run step 1 first.` (wording #21). `before-restore` files never count.
- **Rename (moved collections).** The script computes `map(doc)` for each backup document. For each document in `realms`, `sagas`, `quests`, `dumps`, `forge`, `campfires`, first compare its current `data` with the backup's. If it differs (or isn't in the backup), collect it and neither write nor delete it. Otherwise: new collection lacks the id → write `map(backup doc)`, then delete the old one; new collection has it → delete the old one.
- **Changed documents.** If any were collected: `Stopped: <n> documents changed after the backup:` (wording #22) and a list of `collection/id`.
- **Update in place.** For `asks`, `owl`, `people`: merge only the mapped fields with `ifVersion`; on conflict re-read and retry once; skip documents already in the new form. Never delete.
- **Verify.** Read the board again into a file and run `python3 2026-12-rename.py verify <backup> <after>`: every check in Contracts. Prints `Verify passed` (wording #23) or one `Verify failed: <check>` (wording #24) per failure.
- **Restore plan.** Restore first builds a plan once, saved as `~/glue/backups/restore-plan-<slug8>-<…>.json`: per document id, its source (`backup` or `unmap(current)`) and target collection. Re-runs follow the saved plan. Each new-collection document is deleted only after its old-collection write is confirmed.
- **Restore.** Export the board as `board-<slug8>-before-restore-<…>.json`. For each document id: if its current `data` equals `map(backup data)`, write the backup `data` back to the old collection; if it differs (real work after the migration) or is new, apply `unmap()` to its current data and write that. Delete the new-collection documents. For `asks`, `owl`, `people`, merge the unmapped fields back; never delete. Then `python3 2026-12-rename.py check-restore <backup> <after-restore>` compares `data` (not `version`) for every unchanged document.
- **Which backup.** Verify and Restore always use the earliest `before-rename` backup taken after the last completed restore.
- **Re-runs.** A stop during rename keeps the original backup and `--cleared-at`; re-run from step 2. A new `--cleared-at` and a new backup are needed only if the stop came before any write, or after a full Restore.
- **Rehearsal.** On a throwaway artifact publishing `page-before-<date>.html`: load the real backup, run steps 1–4, stop the rename after 3 documents once and re-run, then restore. The outcome (counts, pass or fail per check, no board data) goes in `docs/migrations/2026-12-rename-rehearsal.md`.

## Contracts
- Backup file: `{"slug", "takenAt", "collections": {"<name>": [{"id", "version", "data"}]}}`.
- `map()` is the design's Appendix. Status map for `state`, `movedBy.from`, `movedBy.to`, `finishFirst[].state`: `rumour`→`backlog`, `planning`→`todo`, `onquest`→`in_progress`, `done`→`done`, `abandoned`→`wont_do`, and `ready` by the ticket's `pr.state`: `merged`→`ready_to_release`, `open`→`in_progress`, anything else or no PR→`todo` with `readyFor: build`. A `movedBy.from` or `movedBy.to` value of `ready` maps as `ready` would for this ticket, by its `pr.state`.
- `unmap()` reverses it: `backlog`→`rumour`, `todo`→`planning` (or `ready` when `readyFor: build` and the backup had `ready`), `in_progress`→`onquest` (or `ready` when the backup had `ready`), `ready_to_release`→`ready`, `done`→`done`, `wont_do`→`abandoned`; field renames reversed. For documents not in the backup, ambiguous values use the first option.
- `verify --after-release` runs only checks (1), (5) and (6), for use after the board is back in use.
- Verify checks: (1) the six moved collections are empty; (2) `asks`, `owl`, `people` counts equal the backup; (3) each new collection's count equals its old collection's backup count; (4) every new document's `data` equals `map(backup data)`; (5) every Appendix id field resolves (null allowed); (6) no old word as a value of `state`, `kind`, `movedBy.*`, `finishFirst[].state`, nor as a field name.

## Error and edge cases
- A write is refused: stop, print the refusal, change nothing else.
- PC not linked: stop before step 1 with `Glue folder not reachable` (wording #16).
- Writes go in batches of at most 50 ops, 2 seconds apart.

## Acceptance criteria
- AC-10.1 The runbook has: Before the first run, 1 Backup, 2 Rename, 3 Update in place, 4 Verify, Restore, Rehearsal, Field map; the script has subcommands `check-ready`, `check-backup`, `map`, `verify` (with `--after-release`), `unmap`, `check-restore`.
- AC-10.2 Nothing under `core/migrations/` holds board data, a board slug, a Notion id or a personal repo name; `scripts/check-names.allow` names no whole file other than `core/migrations/2026-12-rename.md`, `core/migrations/2026-12-rename.py` and `core/migrations/test_2026_12_rename.py`; `path:line-text` entries (single lines, from specs 012 and 013) are allowed.
- AC-10.3 `check-backup` fails on any single changed field (unit tests), and the runbook stops with wording #20.
- AC-10.4 Step 2 refuses without a qualifying `before-rename` backup (wording #21).
- AC-10.5 The three rename cases behave as in Behaviour; changed documents are never deleted (wording #22).
- AC-10.6 `asks`, `owl`, `people` are never deleted, including by restore.
- AC-10.7 `verify` runs the six checks (unit tests per check), with wording #23, #24.
- AC-10.8 `map()` and `unmap()` round-trip every status case in Contracts (unit tests).
- AC-10.10 The rehearsal file records whether the declaration or the `db_rules_get` rules name collections.
- AC-10.9 The rehearsal ran: halfway stop and re-run finished; verify passed; `check-restore` passed. Recorded in `docs/migrations/2026-12-rename-rehearsal.md`.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Unit (pytest, `core/migrations/test_2026_12_rename.py`) | map, unmap, checks on fixtures | U1–U5 |
| Rehearsal on test copy | the runbook end to end | R1–R3 |

- U1 → AC-10.8: each status case maps and unmaps as in Contracts, including `ready` with `pr.state` `closed`.
- U2 → AC-10.3: `check-backup` on two fixture files differing in one nested field fails and names it.
- U3 → AC-10.7: `verify` on fixtures that break each check in turn.
- U4 → AC-10.6: restore on fixtures leaves `asks`, `owl`, `people` present.
- U5 → AC-10.2: `bash scripts/check-names.sh core/` passes.
- R1 → AC-10.4, AC-10.5: step 2 with no backup (refused); with one, stop after 3 documents, re-run (no duplicates); edit an old document, re-run (stopped, listed).
- R2 → AC-10.9: full run, verify passes, restore, `check-restore` passes.
- R3 → AC-10.1: a fresh session follows the runbook from the file alone for R1.

## Files likely to change
- `core/migrations/2026-12-rename.md`, `core/migrations/2026-12-rename.py`, `core/migrations/test_2026_12_rename.py` (new)
- `docs/migrations/2026-12-rename-rehearsal.md` (new), `scripts/check-names.allow`

## Decisions
- Rename in place with a content-checked backup; `asks`, `owl`, `people` never deleted (by you)
- Captures and backups stay in `~/glue/backups/`, never in git (spec review, approved by you)

## Your actions
Nothing to action. Approved 2026-11-30.

## Findings
Build of 2026-12-01 (branch `build/010-migration-runbook`).

**Still open (why the status stays `in-progress`)**
- AC-10.9 and AC-10.10 are not met. The build session couldn't open the real board (no access from Claude Code, and reading it was refused), and Claude Code has no tool for `db_rules_get` or `read_declaration`. The rehearsal ran on a throwaway copy with made-up data instead (R1, R2, and R3 by a fresh session: all passed). Run the Rehearsal with the real backup, and record the rules check, from a claude.ai session before spec 013 starts.

**Unclear or wrong in the spec**
- The behaviour says "the session saves the tool result to the file", but the database tool's `out_dir` files hold only `data`: the `version` and byte count appear only in the tool's listing text. So a session copies those two numbers into an index file, and `assemble` checks each file's size against the listed bytes. That is how "records each document's byte length" is done.
- AC-10.2 says the allow list "lists only" the three migration files. Nothing under `core/migrations/` needs an allow entry, so the list stays empty; the test checks that any whole-file entry names one of the three.
- AC-10.2 changed on 2026-12-02 (owner): spec 012 allow-lists single reader lines in core skills as `path:line-text`, and spec 013 adds one for the catch-up prompt. Whole-file entries are still limited to the three migration files.
- "The script computes `map(doc)`" left it open who compares documents and builds the writes. The script does it all (`rename-plan`, `restore-plan`, `restore-ops`), so the session never compares or retypes data. These and `assemble`, `check-declaration` and `check-backup --list-long` are subcommands beyond AC-10.1's list.
- Restore: "deleted only after its old-collection write is confirmed" needs a fresh read between writing and deleting, so Restore runs in rounds (`restore-ops` until no writes). Review found that edits made between rounds could be lost; the plan now keeps a snapshot of each document, and anything changed since is held for a person (listed with wording #22) instead of overwritten. A person marks what they've settled in the plan's `resolved` list.
- "Which backup: after the last completed restore" needed a record of a completed restore. Restore's last step writes `restore-done-<slug8>-<T>.json`, and `check-ready` reads it.
- The start guard (new collections already have documents) has no wording number. The script prints `Stopped: <collection> already has documents. Resume from step 2 with the original backup and --cleared-at.`
- Wording #22 reads `1 documents` for one document. Kept as approved.
- The design's Appendix says `dumps` → `inbox` is "one document per item". The script copies documents one to one, assuming `dumps` already holds one item per document. If the real board keeps several slips in one `dumps` document, the field map needs a split step: check this in the real rehearsal.

**Decisions the spec left open**
- `finishFirst[].state` of `ready` maps by the entry's own `pr`, or else the ticket it names (`id`, `questId` or `ticketId`).
- `asks.blocks` and `owl` `stale` may be a list or a single link; both work.
- `check-declaration` stops if the declaration's `db` is non-empty or the rules mention any of the 15 collection names as a word. It errs towards stopping.
- Unit tests use `unittest` (pytest also runs them): the machine has Python 3.9 and no pytest.
- Extra tests beyond U1–U5 (rename cases, step 2 refusal, restore held documents, bad input): the real rehearsal couldn't run here, so these behaviours are proved at the unit layer.

**For the next builder**
- The rehearsal of the restore ran before the review's restore changes; the unit tests cover the new behaviour, but the real rehearsal is its first live run.
- The throwaway test copy from this build is a private artifact holding only made-up data; delete it once the real rehearsal is done.
