Glue quest: glue-013-release-day
# 013 · Release day

Status: draft
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.7, 7)
Depends on: 010, 011, 012
Ships in: the release itself

## Summary
- One checklist takes the personal setup from the old names to the new ones in a single sitting, with the board frozen.
- Both scheduled tasks are rewritten to the new names, so nothing brings the old ones back.
- Checks the next morning and a week later confirm nothing slipped through.
- Status: waiting for your sign-off.

## Scope
`docs/release/glue-revamp-round1.md`: the release-day checklist, the two rewritten task prompts, and the switch steps for the claude.ai account and the work PC. Then running it.

## Out of scope
- Building anything (specs 007–012)
- Round 2

## Behaviour
- **Checklist order** (each step ticked with its time in the file):
  1. Tell Christine the board is frozen; pause "Glue catch-up" and "Owl weekly sweep"; close or reload every open board tab.
  2. Apply every Notion Waiting row and `glue-pending/` file to the board; note the time.
  3. Run the runbook (spec 010) steps 1–4 on the real board, giving it the time from step 2.
  4. Publish the page from spec 011.
  5. Merge spec 012 and publish `glue-*` 0.2.0.
  6. On claude.ai: Check for updates on the `glue-harness` marketplace; install `glue-core` and `glue-personal`; remove `harness-core` and `harness-personal`. In Claude Code: `/reload-plugins`; `claude plugin list` shows only `glue-core@synced` and `glue-personal@synced`.
  7. Run verify again; replace both task prompts with the files below; turn both tasks on; tell Christine the board is back.
  8. Next morning and one week later: run verify; check the catch-up wrote only `pullRequests`, `tickets`, `epics`.
- **Task prompts.** `docs/release/glue-catch-up.prompt.md` and `docs/release/owl-weekly-sweep.prompt.md` are today's prompts with every old collection, field and status replaced by the Appendix and status table; the catch-up matches `glue:<id>`, `ticket:<id>`, `quest:<id>`, `Glue ticket:` and `Glue quest:`.
- **Work PC (when convenient).** `claude plugin marketplace update harness`; `claude plugin install glue-core@glue` and `glue-work@glue`; `claude plugin uninstall harness-core@harness` and `harness-work@harness`; restart; create `~/glue/owl/`. If the marketplace name doesn't resolve, `claude plugin marketplace add yousuf-mj/glue-harness` first.
- **Stop.** If step 3 stops (backup check or changed documents), do not continue: unpause nothing, fix, and restart from step 3.

## Contracts
- Prompts are complete standalone instructions (each scheduled run starts a fresh session).
- The checklist file records, per step: time done, by whom, and the result line (for step 3, the verify output).

## Error and edge cases
- Any check in step 6 or 7 fails: run the rollback in the design (section 7): pause tasks, restore the page version, run the runbook's restore, reinstall `harness-*` from `v0.1.14`, put back the old prompts.

## Acceptance criteria
- AC-13.1 `docs/release/glue-revamp-round1.md` has the eight steps and the rollback, in that order.
- AC-13.2 Both prompt files exist and contain none of the old names (`scripts/check-names.sh` run on `docs/release/` passes, allowing `quest:` and `Glue quest:` in the catch-up's matching rule).
- AC-13.3 After step 6, `claude plugin list` on the personal PC shows `glue-core@synced` and `glue-personal@synced` and no `harness-*`.
- AC-13.4 Verify passes at step 7, the next morning and one week later, recorded in the checklist file.
- AC-13.5 The catch-up's first run after release writes only to `pullRequests`, `tickets` and `epics`.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Script | prompts free of old names | T1 |
| Release run | steps and checks | T2 |

- T1 → AC-13.2: run the name check on `docs/release/`.
- T2 → AC-13.1, AC-13.3–13.5: run the checklist; each step's result is recorded in the file.

## Files likely to change
- `docs/release/glue-revamp-round1.md`, `docs/release/glue-catch-up.prompt.md`, `docs/release/owl-weekly-sweep.prompt.md` (new)
- The two scheduled tasks (prompts replaced in step 7)

## Decisions
- Freeze the board for the release; verify after the switch, next morning and after a week (by you)

## Your actions
- [ ] Approve this spec (blocks build)
