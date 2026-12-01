Glue quest: glue-012-core-rename
# 012 · Core rename to Glue (0.2.0)

Status: done
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (2, 3.4, 3.5, 6)
Depends on: 007, 008
Ships in: glue-core 0.2.0, glue-personal 0.2.0, glue-work 0.2.0, marketplace `glue`. **The PR stays open and unmerged until spec 013 step 6.** Merging it is the release.

## Summary
- Every skill uses Project / Epic / Ticket and the new statuses; no game words are left in core.
- `add-to-quest` becomes `add-to-glue`; the plugins become `glue-core`, `glue-personal` and `glue-work`.
- Specs already carrying `Glue quest:` still find their tickets.
- A spec approval and a merged PR no longer share one status.
- Status: signed off 2026-11-30.

## Scope
Rewrite core skill text to the new names and statuses, rename the skill, the plugins and the marketplace, move script copies to `.glue/`, and extend the name check to whole words.

## Out of scope
- The board's data and page (specs 010, 011)
- Publishing and switching machines (spec 013)

## Behaviour
- **Names.** Every core skill says project/epic/ticket, `backlog`/`todo`/`in_progress`/`ready_to_release`/`done`/`wont_do`, `inbox`, `pullRequests`, `catchups`, `stageHistory`, `assigneeIds`, `docs`, and the collection names in the design's Appendix.
- **add-to-glue.** The skill folder is `core/skills/add-to-glue/`, `name: "add-to-glue"`, triggers "add to glue" and "update Glue". Every "Tell Glue" section calls it.
- **Statuses per skill.** As the design's table in section 2: spec approved → `todo` + `readyFor: build` (write-spec, quick-spec, roadmap); write-spec stage finished (and `add-to-glue`'s stage check) when every spec ticket has `readyFor: build` or is `in_progress`, `ready_to_release` or `done`; build gate → `in_progress` (build-from-spec); PR opened → `in_progress`; PR merged → `ready_to_release`; deploy → `done` from `ready_to_release` + merged; owl stale = `backlog`, or `todo` with no `readyFor`; owl Finish first = `todo` + `readyFor: build`, `in_progress`, `ready_to_release`.
- **No board.** The `board: none` rules from spec 007 stay, in the new words: no ticket created or moved and no `Glue ticket:` or `glue:` line under `board: none`.
- **Inbox line.** `add-to-glue`'s line ends `(from add-to-glue)` (wording #27).
- **Notion backup (spec 014).** `add-to-glue` keeps spec 014's rules unchanged in the new words: under `board: none`, a folder that can't be reached parks the inbox line in the `missed-updates` database, and the catch-up appends Waiting rows to `inbox.md`. The catch-up also accepts rows whose line ends `(from add-to-quest)`, parked before the rename, and appends them as they are. That reader line goes in `scripts/check-names.allow` as `path:line-text`.
- **Old Owl files.** Owl reads `focus-*.md` files with either `questId`/`sagaId` or `ticketId`/`epicId`, and writes only the new names.
- **Folder message.** Both profile hooks print `Glue folder not found at ~/glue/. Create it from the glue-files template in the glue-core plugin.` (wording #26).
- **Keys.** write-spec, quick-spec and build-from-spec write `Glue ticket: <id>` (only when a board is set). add-to-glue, build-from-spec and owl accept `Glue ticket:`, `Glue quest:` and `glue:<id>`.
- **Folder users.** `me`, `journal`, `people` read `folder:` from `## Glue` and use `<folder>/.glue/`; `mark.py` and `telemetry_report.py` carry `glue-scripts-version`; `people`'s scripts keep `people-scripts-version`. When `<folder>/.harness/` exists and `<folder>/.glue/` doesn't, the skill moves it once and says `Moved ~/glue/.harness/ to ~/glue/.glue/` (wording #25).
- **Plugins.** Folders stay (`core/`, `profiles/personal/`, `profiles/work/`); `plugin.json` names become `glue-core`, `glue-personal`, `glue-work`, version 0.2.0; `.claude-plugin/marketplace.json` `name` becomes `glue`. `pull-core.sh` and the command (renamed `update-glue.md`) use `glue` and the new plugin names. The `v0.1.14` tag is made on release day (spec 013 step 6), not by this spec.
- **Profiles.** Vocabulary lines go from both profiles; `writing`'s "Use the profile's vocabulary" becomes "Use Glue's words: project, epic, ticket".

## Contracts
- `scripts/check-names.sh` gains a word check, on by default from 0.2.0 and alone with `--words`: a case-insensitive whole-word search of the given paths (default `core/` and `profiles/`; the literal check stays on `core/` only, because `profile-personal` holds the board slug) for `realms?`, `sagas?`, `quests?`, `rumour`, `onquest`, `campfires?`, `dumps`, `scrolls`, `heroIds`, `heroName`, `forge`. It ignores `json.dumps` and entries in `scripts/check-names.allow`: the `Glue quest:` reader lines (as `path:line-text`) and `core/migrations/2026-12-rename.md`, `2026-12-rename.py` and `test_2026_12_rename.py`. `harness` is not checked (it appears in `.harness/` and `glue-harness`). `journal`'s "If he dumps several things" becomes "If he lists several things".
- `GLOSSARY.md`: Glue defined as the whole system (design 2); the work vocabulary section becomes the only vocabulary.

## Error and edge cases
- A skill finds an old status on the board (a writer slipped through): treat it by the design's map and write only the new value.
- Moving `.harness/` fails (permissions): say so in one line and keep using `.harness/` for that run.

## Acceptance criteria
- AC-12.1 `bash scripts/check-names.sh` passes, including the whole-word search.
- AC-12.2 `core/skills/add-to-glue/SKILL.md` exists with the name and triggers above; `core/skills/add-to-quest/` is gone; `git grep -n "add-to-quest" core/ profiles/` returns only the catch-up reader line that AC-12.10 needs, which is listed in `scripts/check-names.allow`.
- AC-12.3 Every status rule in Behaviour, including the stage check, appears in the named skill, and no skill sets `ready_to_release` except on a merged PR.
- AC-12.8 The PR is not merged before spec 013 step 6.
- AC-12.9 Wording #26 and #27 appear word for word; Owl reads old and new focus files.
- AC-12.4 Key lines: writers write `Glue ticket:`; the three readers accept all three forms.
- AC-12.5 `me`, `journal`, `people`, `mark.py`, `telemetry_report.py` use `folder:` and `.glue/`, with the one-time move and wording #25.
- AC-12.6 Plugin names, versions and marketplace name are as above.
- AC-12.7 `GLOSSARY.md` and `README.md` use only the new names.
- AC-12.10 `add-to-glue` has spec 014's parking and catch-up rules, and its catch-up accepts lines ending `(from add-to-quest)` or `(from add-to-glue)`.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Script | name check | T1 |
| Shell | `.harness` move, versions | T2, T3 |
| Hand check | statuses, keys, Notion backup | T4, T5 |

- T1 → AC-12.1, AC-12.2, AC-12.7: run the check; `git grep` for `add-to-quest` (only the allow-listed catch-up line).
- T2 → AC-12.5: temp folder with `.harness/telemetry/mark.py`; run the `me` step; expect `.glue/` and wording #25.
- T3 → AC-12.6: read the three `plugin.json` files and `marketplace.json`.
- T4 → AC-12.3, AC-12.4: load the skills from the branch with a temporary `## Glue` block whose `board:` is the test copy's slug (spec 010) and whose `repos:` holds a scratch repo; never the real board slug. With a test spec carrying `Glue quest: t1`, run build-from-spec's gate; expect ticket `t1` at `in_progress` on the test copy.
- T5 → AC-12.10: read `add-to-glue`'s board rule and sections 0a and 0b against spec 014's AC-14.2 to AC-14.6, and check the catch-up names both line endings.

## Files likely to change
- Every `core/skills/*/SKILL.md` that uses the old names (about 25), `core/skills/add-to-quest/` → `core/skills/add-to-glue/`
- `core/hooks/mark.py`, `core/hooks/telemetry_report.py`, `core/hooks/pull-core.sh`, `core/commands/update-harness.md` → `update-glue.md`
- `core/skills/people/*.sh`
- `.claude-plugin/marketplace.json`, the three `plugin.json`, both profile skills and both profile `hooks/hooks.json`
- `scripts/check-names.sh`, `scripts/check-names.allow`, `GLOSSARY.md`, `README.md`, `CHANGELOG.md`

## Decisions
- Full rename, stored data included; Project / Epic / Ticket (by you)
- Plugin folders keep their paths; only names change (agent recommendation, confirmed by you at sign-off)

## Your actions
Nothing to action. Approved 2026-11-30.

## Findings
Built 2026-12-01 on `build/012-core-rename`.

**Unclear or wrong in the spec**
- AC-12.2 said `git grep -n "add-to-quest" core/ profiles/` returns nothing, but the Notion backup bullet and AC-12.10 need add-to-glue's catch-up to name `(from add-to-quest)`. Changed AC-12.2 and T1 during the build to allow that one line, which is in `scripts/check-names.allow`.
- T4 needs a board test copy (spec 010) and a `## Glue` block naming it. Neither was reachable from the build, so T4 is open. AC-12.3 and AC-12.4 were checked by reading the skill text, not by a live run.
- The edge case "a skill finds an old status: treat it by the design's map" can't list the map in core: `rumour` and `onquest` are word-check hits, and the spec's allow list doesn't cover them. add-to-glue section 3 points at the status map in `migrations/2026-12-rename.md` (spec 010) and spells out only the `ready` split; owl and build-from-spec point at add-to-glue section 3. If 010's runbook doesn't land, that pointer dangles.

**Surprises in the code**
- `glue-core` was already at 0.1.15 and `glue-work` at 0.1.7 on main (spec 014 shipped after the spec was written); all three now go to 0.2.0 as the spec says.
- The design's `Core version` line was already gone from both profiles.
- The whole-word check doesn't catch `questId`, `sagaId` or `realmId` (word characters continue). Those were rewritten by hand; Owl's old-record reader keeps `questId`/`sagaId` on purpose.

**Decisions the spec left open**
- `check-names.sh` with explicit paths runs both checks on them; with no paths, the literal check covers `core/` and the word check covers `core/` plus `profiles/` when it exists. `--words` must be the first argument.
- The `.harness/` to `.glue/` move is one shell line, identical in `me`, `journal` and `people` (T2 runs the exact line from the skills). It runs at the start of each Claude-app shell call and is silent after the move. The move-failure line, not in the wording table, is `Couldn't move ~/glue/.harness/ to ~/glue/.glue/: using .harness/ for now`.
- write-spec and quick-spec create a ticket at `todo` with `readyFor: null` when the draft lands, then set `readyFor: build` on approval (state stays `todo`).
- The Notion `Event` option add-to-glue writes is "New ticket" (design section 4); the Notion option itself is renamed on release day.
- New test file `scripts/test_core-rename.sh` holds T1's repo-level checks, T2 and T3: no existing test file covered plugin manifests or the folder users.

**For the next builder**
- Merging this PR is the release: keep it open until spec 013 step 6 (AC-12.8). Spec 013's files merge first.
- If spec 010 changes its file names, update the three `core/migrations/` lines in `scripts/check-names.allow` and add-to-glue section 3's pointer.
- `check-names.sh` allow entries match the path exactly as passed: `./core` won't match `core/...` entries.
