# Rehearsal: 2026-12 board rename

## Summary
- The runbook ran end to end on a throwaway test copy with **made-up data**: the step 2 refusal, the stop after 3 documents and re-run, the changed-document stop, verify and restore all passed.
- A fresh session ran it from the runbook alone (R3). Its notes were fixed in the runbook the same day.
- **Still to do before spec 013:** the rehearsal on the real board's backup, and the check of the real board's declaration and rules. The build session couldn't open the board or read its rules, so neither has run.
- No board data, slug or ids are in this file.

## Run 1: made-up data (2026-12-01, build of spec 010)
Test copy: a new private artifact with a stand-in page (not the captured board page) and 12 made-up documents in the old names. Backups and plans were kept in the session's scratch folder, not `~/glue/backups/`. "Before the first run" steps 1–4 were skipped: there was no real board in this run.

| Step | Result |
|---|---|
| Step 2 with no backup | Pass: refused with `No checked backup for this board. Run step 1 first.` |
| Step 1 backup and `check-backup` (with one long-text single read) | Pass: `Backup check passed` |
| Step 2, stopped after 3 documents (6 writes) | Pass |
| Step 2 re-run | Pass: 5 documents moved in 10 writes; tickets 3, no duplicates |
| Changed document written back with old names | Pass: `Stopped: 1 documents changed after the backup:` and its `collection/id` |
| Step 3 update in place | Pass: 4 updates |
| Step 4 `verify` | Pass: `Verify passed` (and with `--after-release`) |
| Restore | Pass: 8 moved and 4 kept documents planned; 3 rounds (12 writes, 8 deletes, none) |
| `check-restore` | Pass: `Restore check passed` |

Counts before: realms 1, sagas 1, quests 3, dumps 1, forge 1, campfires 1, asks 1, owl 2, people 1; new collections 0.
Counts after verify: old collections 0; projects 1, epics 1, tickets 3, inbox 1, pullRequests 1, catchups 1; asks 1, owl 2, people 1.
Counts after restore: the same as before, data identical to the backup.

This run used the restore code from before the code review. Review then changed Restore to hold documents edited between rounds and to reuse its plan; the unit tests cover that, and Run 2 is its first live run.

## Declaration and rules (AC-10.10)
**Not checked yet.** Checked 2026-11-30: the declaration's `db` is `{}`. The rules (`db_rules_get`) have not been read: no session in this build could open the board, and Claude Code has no tool that reads an artifact's rules or declaration. Record the result here when "Before the first run" step 3 runs: `rules name collections: yes / no`, `declaration names collections: yes / no`.

## Run 2: the real board's backup
**Not run yet.** Follow the runbook's Rehearsal section from a session that can read the board, and add the results here in the same table.
