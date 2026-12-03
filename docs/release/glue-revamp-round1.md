# Release day: Glue revamp round 1

## Summary
- This checklist moves the personal setup from the old names to Project / Epic / Ticket in one sitting, with the board frozen (spec 013).
- Both scheduled tasks get new prompts, so nothing writes the old names afterwards.
- The rollback at the end works on claude.ai. Read it before you start.
- Do the steps in order. After each step, fill in its time, who did it and its result. Steps 3, 8 and 9 record the verify output.

`<script>` and `<B>` are as defined in the runbook, `core/migrations/2026-12-rename.md` (spec 010). `<cleared-at>` is the time from step 2.

## Before the day
- [ ] `glue-catch-up.before.md` and `owl-weekly-sweep.before.md` hold the current task prompts. Check they still match the scheduled-task list; export them again if a prompt has changed.
- [ ] `glue-catch-up.prompt.md` and `owl-weekly-sweep.prompt.md` are ready to paste at step 8.
- [ ] This file and the four prompt files are merged to main, and #33 (spec 012) is still open.
- [ ] Spec 010's real rehearsal is recorded in `docs/migrations/2026-12-rename-rehearsal.md` from a claude.ai session (AC-10.9), including whether the rules or the declaration name collections (AC-10.10).
- [ ] Spec 011's page is built and saved as `~/glue/backups/page-after-<YYYYMMDD>.html`, and `~/glue/backups/page-before-<date>.html` exists for the rollback.

## Steps
1. [ ] **Stop every writer.**
   - Tell Christine the board is frozen.
   - Pause the scheduled tasks "Glue catch-up" and "Owl weekly sweep". The task list also has an older "Glue catch-up" copy, paused since 18 Nov, that still holds the old prompt: delete it.
   - Close or reload every open board tab.
   - Close every other open Claude chat or session.
   - Write down which **personal** claude.ai accounts have the skills: yours, and Christine's if she has them. The work account is never part of this list.

   Time: · By: · Result:

2. [ ] **Clear parked updates.** Apply every Notion "Glue missed updates" row with Status Waiting, and every `glue-pending/` file, to the board. Write the time down as `<cleared-at>` (ISO 8601, UTC).

   Time: · By: · `<cleared-at>`: · Result:

3. [ ] **Migrate.** In this operator session only, run the runbook's "Before the first run" (including `check-declaration`), then its steps 1 to 4. Run no "Tell Glue" or "Park ideas" step until step 8.

   Time: · By: · Verify output:

4. [ ] **Publish the page.** Publish spec 011's page with `publish_version`, passing `title: "Glue"` and the board's current `shared_live` value from `get_artifact`.

   Time: · By: · Result:

5. [ ] **Rename the Notion option.** In Notion "Glue missed updates", rename the `Event` option "New quest" to "New ticket".

   Time: · By: · Result:

6. [ ] **Release 0.2.0.**
   - Tag `v0.1.14` on main's current commit, the last one before 0.2.0, and push the tag: `git fetch origin main && git tag v0.1.14 origin/main && git push origin v0.1.14`. If the tag already exists, stop and check which commit it names.
   - Merge main into #33's branch. If `scripts/check-names.allow` conflicts, keep both sets of lines; if `specs/glue-revamp/README.md` conflicts, keep 012's row from #33 and 013's row from main. Run its tests again. If any fails, don't merge #33: use the rollback.
   - Merge #33.

   Time: · By: · Tagged commit: · Result:

7. [ ] **Switch the personal accounts.** On every personal claude.ai account from step 1, never the work account:
   - Customize > Plugins > the `glue-harness` marketplace > **Check for updates**.
   - Install `glue-core` and `glue-personal`.
   - Remove `harness-core` and `harness-personal`.
   - In Claude Code, run `/reload-plugins`. `claude plugin list` must show `glue-core@synced` and `glue-personal@synced` and no `harness-*`.

   Time: · By: · `claude plugin list` output:

8. [ ] **Turn the writers back on.**
   - Read the board into a new `after-<T>` (runbook, "Reading the board"), then run `<script> verify <backup> <B>/after-<T>.json`.
   - Replace the "Glue catch-up" prompt with `glue-catch-up.prompt.md`, and the "Owl weekly sweep" prompt with `owl-weekly-sweep.prompt.md`.
   - Turn both tasks on.
   - Tell Christine the board is back.

   Time: · By: · Verify output:

9. [ ] **Check after release.** Next morning, and again one week later, read the board into a new `after-<T>`, then run `<script> verify --after-release <B>/after-<T>.json` on that file. Check the catch-up wrote only to `pullRequests`, `tickets` and `epics`, and that its first run wrote at least one document or said why it wrote none.

   Next morning. Time: · By: · Verify output: · Catch-up wrote:

   One week later. Time: · By: · Verify output: · Catch-up wrote:

## Stop rule
- If step 3 stops, unpause nothing and fix the cause.
- If any document was already written, keep the backup and `<cleared-at>`, and run the runbook again from its step 2.
- Only if it stopped before any write, restart from step 2 of this checklist with a new `<cleared-at>`.

## Work claude.ai account (when convenient)
- Customize > Plugins > the marketplace > **Check for updates**.
- Install `glue-core` and `glue-work`. Remove `harness-core` and `harness-work`.
- Never install `glue-personal` on this account.

## Work PC (when convenient)
1. `claude plugin marketplace update harness`. If `glue` doesn't resolve in the next step, run `claude plugin marketplace add yousuf-mj/glue-harness` first.
2. `claude plugin install glue-core@glue` and `claude plugin install glue-work@glue`.
3. `claude plugin uninstall harness-core@harness` and `claude plugin uninstall harness-work@harness`.
4. If `token-meter@harness` is installed: `claude plugin install token-meter@glue`, then `claude plugin uninstall token-meter@harness`.
5. Restart Claude Code and create `~/glue/owl/`.

## After release
A failed `verify --after-release` at step 9 is not a rollback. Run the runbook's step 2 for the documents it lists, then find the writer and switch it off (design 3.8).

## Rollback
Use this when any check in steps 3 to 8 fails after step 3 changed data.
1. Pause both tasks.
2. Republish `~/glue/backups/page-before-<date>.html` with `publish_version`, passing `title: "Glue Side Quests"` and the current `shared_live` value.
3. Run the runbook's Restore.
4. If #33 is merged: on main, revert its merge, and bump `harness-core`, `harness-personal` and `harness-work` each to one patch version above its last `harness-*` version (on 2 Dec: 0.1.17, 0.1.2 and 0.1.8). On claude.ai, **Check for updates**, reinstall `harness-core` and `harness-personal`, and remove the `glue-*` plugins.
5. Put back the `.before.md` prompts and turn both tasks on, rename the Notion option back to "New quest" (if step 5 ran), and lift the freeze.

   Time: · By: · Result:
