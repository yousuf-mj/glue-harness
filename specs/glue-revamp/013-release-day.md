Glue quest: glue-013-release-day
# 013 · Release day

Status: in-progress
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.7, 7)
Depends on: 010, 011 (built, page not yet published), 012 (PR green, not merged)
Ships in: the release itself

## Summary
- One checklist takes the personal setup from the old names to the new ones in one sitting, with the board frozen.
- Both scheduled tasks are rewritten to the new names, so nothing brings the old ones back.
- A rollback that works on claude.ai is written down before anything changes.
- Checks the next morning and a week later confirm nothing slipped through.
- Status: signed off 2026-11-30.

## Scope
`docs/release/glue-revamp-round1.md` (checklist and rollback), the current task prompts exported, the two rewritten prompts, then running it. Built before 012 merges: merging 012 is step 6 of the checklist.

## Out of scope
- Building anything (specs 007–012)
- The 0.1.14 rollout (README "Releasing")

## Behaviour
- **Before the day.** Export the two current prompts from the scheduled-task list to `docs/release/glue-catch-up.before.md` and `docs/release/owl-weekly-sweep.before.md`. Write `glue-catch-up.prompt.md` and `owl-weekly-sweep.prompt.md`: the same instructions with every old collection, field and status replaced by the design's Appendix and status table; the catch-up matches `glue:<id>`, `ticket:<id>`, `quest:<id>`, `Glue ticket:` and `Glue quest:`.
- **Checklist order** (each step ticked with its time and result in the file):
  1. List every writer and stop it: tell Christine the board is frozen; pause "Glue catch-up" and "Owl weekly sweep"; close or reload every open board tab; close every other open Claude chat or session; note which **personal** claude.ai accounts have the skills (yours; Christine's if she has them). The work account is never part of this list.
  2. Apply every Notion Waiting row and `glue-pending/` file to the board; note the time (`--cleared-at`).
  3. In this operator session only, with no "Tell Glue" or "Park ideas" step run until step 8: run the runbook (spec 010) steps 1–4.
  4. Publish the page from spec 011 with `publish_version`, passing `title: "Glue"` and the board's current `shared_live` value (from `get_artifact`).
  5. In Notion "Glue missed updates", rename the `Event` option "New quest" to "New ticket".
  6. Tag `v0.1.14` on main's current commit (the last before 0.2.0) and push the tag; then merge 012's PR.
  7. On every personal claude.ai account from step 1 (never the work account): Check for updates on the `glue-harness` marketplace; install `glue-core` and `glue-personal`; remove `harness-core` and `harness-personal`. In Claude Code: `/reload-plugins`; `claude plugin list` shows only `glue-core@synced` and `glue-personal@synced`.
  8. Run verify again; replace both task prompts with the `.prompt.md` files; turn both tasks on; tell Christine the board is back.
  9. Next morning and one week later: run `verify --after-release`; check the catch-up wrote only `pullRequests`, `tickets`, `epics`.
- **Work claude.ai account (when convenient).** Check for updates on the marketplace; install `glue-core` and `glue-work`; remove `harness-core` and `harness-work`; never install `glue-personal`.
- **Work PC (when convenient).** `claude plugin marketplace update harness`; `claude plugin install glue-core@glue` and `glue-work@glue`; `claude plugin uninstall harness-core@harness` and `harness-work@harness`; if `token-meter@harness` is installed, `claude plugin install token-meter@glue` and `claude plugin uninstall token-meter@harness`; restart; create `~/glue/owl/`. If `glue` doesn't resolve: `claude plugin marketplace add yousuf-mj/glue-harness` first.
- **After release.** A failed `verify --after-release` at step 9 is not a rollback: run the runbook's step 2 for the listed documents, then find and switch off the writer (design 3.8).
- **Stop rule.** If step 3 stops, unpause nothing and fix the cause. If any document was already written, keep the backup and `--cleared-at` and re-run the runbook from its step 2. Only if it stopped before any write, restart from step 2 of this checklist with a new `--cleared-at`.
- **Rollback** (any check in steps 3–8 fails after step 3 changed data):
  1. Pause both tasks.
  2. Republish `~/glue/backups/page-before-<date>.html` with `publish_version`, passing `title: "Glue Side Quests"` and the current `shared_live` value.
  3. Run the runbook's Restore.
  4. On main, revert 012's merge and bump `harness-core`, `harness-personal`, `harness-work` each to one patch version above its last `harness-*` version (on 2 Dec: 0.1.17, 0.1.2, 0.1.8); on claude.ai, Check for updates, reinstall `harness-core` and `harness-personal`, remove `glue-*`.
  5. Put back the `.before.md` prompts; rename the Notion option back; lift the freeze.

## Contracts
- Prompts are complete standalone instructions (each scheduled run starts a fresh session) and each contains the personal `## Glue` block from spec 007 word for word.
- Checklist file records per step: time, by whom, result line (verify output for steps 3, 8, 9).

## Acceptance criteria
- AC-13.1 `docs/release/glue-revamp-round1.md` has the nine steps, the stop rule, the work-PC steps and the five rollback steps, in that order.
- AC-13.2 Both `.before.md` and both `.prompt.md` files exist; `bash scripts/check-names.sh --words docs/release/*.prompt.md` passes, with the catch-up's single matching-rule line listed in `scripts/check-names.allow`.
- AC-13.8 Both `.prompt.md` files contain `board: 74ef3f29-ee4e-4a18-9987-c80792cc1b88` and the personal `repos:` line; the catch-up's first run after release writes at least one document or reports why it wrote none.
- AC-13.3 After step 7, `claude plugin list` on the personal PC shows `glue-core@synced` and `glue-personal@synced` and no `harness-*`.
- AC-13.4 `verify` passes at step 8, and `verify --after-release` the next morning and one week later, recorded in the checklist file.
- AC-13.5 The catch-up's first run after release writes only to `pullRequests`, `tickets` and `epics`.
- AC-13.7 Tag `v0.1.14` exists on the commit before 012's merge.
- AC-13.6 The checklist file and both prompts are merged to main before 012's PR merges.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Script | prompts free of old names | T1 |
| Release run | steps and checks | T2 |

- T1 → AC-13.2: the check above.
- T2 → AC-13.1, AC-13.3–13.6: run the checklist; each result is recorded in the file.

## Files likely to change
- `docs/release/glue-revamp-round1.md`, `docs/release/*.before.md`, `docs/release/*.prompt.md` (new), `scripts/check-names.allow`
- The two scheduled tasks (prompts replaced in step 8)

## Decisions
- Freeze the board for the release; verify after the switch, next morning and after a week (by you)
- Rollback reverts 012 and bumps to 0.1.15, because claude.ai can't install from a tag (spec review, approved by you)
- The catch-up prompt converts an old status that a writer slipped onto the board through the runbook's status map, as add-to-glue does in spec 012, and writes only the new value (by you, 3 Dec 2026, after review).
- Build correction (2 Dec 2026, Route: feature, in scope): #35 moved `harness-core` to 0.1.16, so a rollback to 0.1.15 would be a downgrade that Check for updates may not offer. The rollback now bumps each plugin one patch above its last `harness-*` version.

## Your actions
Nothing to action. Approved 2026-11-30.
