Glue quest: glue-012-core-rename
# 012 · Core rename to Glue (0.2.0)

Status: draft
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (2, 3.4, 3.5, 6)
Depends on: 007, 008
Ships in: glue-core 0.2.0, glue-personal 0.2.0, glue-work 0.2.0, marketplace `glue`

## Summary
- Every skill uses Project / Epic / Ticket and the new statuses; no game words are left in core.
- `add-to-quest` becomes `add-to-glue`; the plugins become `glue-core`, `glue-personal` and `glue-work`.
- Specs already carrying `Glue quest:` still find their tickets.
- A spec approval and a merged PR no longer share one status.
- Status: waiting for your sign-off.

## Scope
Rewrite core skill text to the new names and statuses, rename the skill, the plugins and the marketplace, move script copies to `.glue/`, and extend the name check to whole words.

## Out of scope
- The board's data and page (specs 010, 011)
- Publishing and switching machines (spec 013)

## Behaviour
- **Names.** Every core skill says project/epic/ticket, `backlog`/`todo`/`in_progress`/`ready_to_release`/`done`/`wont_do`, `inbox`, `pullRequests`, `catchups`, `stageHistory`, `assigneeIds`, `docs`, and the collection names in the design's Appendix.
- **add-to-glue.** The skill folder is `core/skills/add-to-glue/`, `name: "add-to-glue"`, triggers "add to glue" and "update Glue". Every "Tell Glue" section calls it.
- **Statuses per skill.** As the design's table in section 2: spec approved → `todo` + `readyFor: build` (write-spec, quick-spec, roadmap); build gate → `in_progress` (build-from-spec); PR opened → `in_progress`; PR merged → `ready_to_release`; deploy → `done` from `ready_to_release` + merged; owl stale = `backlog`, or `todo` with no `readyFor`; owl Finish first = `todo` + `readyFor: build`, `in_progress`, `ready_to_release`.
- **Keys.** write-spec, quick-spec and build-from-spec write `Glue ticket: <id>`. add-to-glue, build-from-spec and owl accept `Glue ticket:`, `Glue quest:` and `glue:<id>`.
- **Folder users.** `me`, `journal`, `people` read `folder:` from `## Glue` and use `<folder>/.glue/`; `mark.py` and `telemetry_report.py` carry `glue-scripts-version`; `people`'s scripts carry `glue-people-version`. When `<folder>/.harness/` exists and `<folder>/.glue/` doesn't, the skill moves it once and says `Moved ~/glue/.harness/ to ~/glue/.glue/` (wording #25).
- **Plugins.** Folders stay (`core/`, `profiles/personal/`, `profiles/work/`); `plugin.json` names become `glue-core`, `glue-personal`, `glue-work`, version 0.2.0; `.claude-plugin/marketplace.json` `name` becomes `glue`. `pull-core.sh` and the command (renamed `update-glue.md`) use `glue` and the new plugin names. Tag `v0.1.14` on the last 0.1.x commit before merging.
- **Profiles.** Vocabulary lines go from both profiles.

## Contracts
- `scripts/check-names.sh` adds a case-insensitive whole-word search of `core/` and `profiles/` for `realms?`, `sagas?`, `quests?`, `rumour`, `onquest`, `campfires?`, `dumps`, `scrolls`, `heroIds`, `heroName`, `forge`, `harness`; ignores `json.dumps`, lines matching `Glue quest:`, and paths in `scripts/check-names.allow` (`core/migrations/`).
- `GLOSSARY.md`: Glue defined as the whole system (design 2); the work vocabulary section becomes the only vocabulary.

## Error and edge cases
- A skill finds an old status on the board (a writer slipped through): treat it by the design's map and write only the new value.
- Moving `.harness/` fails (permissions): say so in one line and keep using `.harness/` for that run.

## Acceptance criteria
- AC-12.1 `bash scripts/check-names.sh` passes, including the whole-word search.
- AC-12.2 `core/skills/add-to-glue/SKILL.md` exists with the name and triggers above; `core/skills/add-to-quest/` is gone; `git grep -n "add-to-quest" core/ profiles/` returns nothing.
- AC-12.3 Every status rule in Behaviour appears in the named skill, and no skill sets `ready_to_release` except on a merged PR.
- AC-12.4 Key lines: writers write `Glue ticket:`; the three readers accept all three forms.
- AC-12.5 `me`, `journal`, `people`, `mark.py`, `telemetry_report.py` use `folder:` and `.glue/`, with the one-time move and wording #25.
- AC-12.6 Plugin names, versions and marketplace name are as above; tag `v0.1.14` exists.
- AC-12.7 `GLOSSARY.md` and `README.md` use only the new names.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Script | name check | T1 |
| Shell | `.harness` move, versions | T2, T3 |
| Hand check | statuses, keys | T4 |

- T1 → AC-12.1, AC-12.2, AC-12.7: run the check; `git grep` for `add-to-quest`.
- T2 → AC-12.5: temp folder with `.harness/telemetry/mark.py`; run the `me` step; expect `.glue/` and wording #25.
- T3 → AC-12.6: read the three `plugin.json` files and `marketplace.json`; `git tag -l v0.1.14`.
- T4 → AC-12.3, AC-12.4: with a test spec carrying `Glue quest: t1`, run build-from-spec's gate on the test board copy; expect ticket `t1` at `in_progress`.

## Files likely to change
- Every `core/skills/*/SKILL.md` that uses the old names (about 25), `core/skills/add-to-quest/` → `core/skills/add-to-glue/`
- `core/hooks/mark.py`, `core/hooks/telemetry_report.py`, `core/hooks/pull-core.sh`, `core/commands/update-harness.md` → `update-glue.md`
- `core/skills/people/*.sh`
- `.claude-plugin/marketplace.json`, the three `plugin.json`, both profile skills
- `scripts/check-names.sh`, `scripts/check-names.allow`, `GLOSSARY.md`, `README.md`, `CHANGELOG.md`

## Decisions
- Full rename, stored data included; Project / Epic / Ticket (by you)
- Plugin folders keep their paths; only names change (agent recommendation, not yet confirmed)

## Your actions
- [ ] Choose wording row 25
- [ ] Approve this spec (blocks build)
