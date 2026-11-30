Glue quest: glue-009-glue-folder
# 009 · Glue folder template

Status: draft
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.1, 3.5, 7 step 2)
Depends on: none
Ships in: harness-core 0.1.14, harness-personal 0.1.1 (old names)

## Summary
- One folder template serves both profiles, and includes `backups/` and `owl/`.
- When `~/glue/` is missing, the session start says exactly how to create it.
- The personal PC gets its `~/glue/` folder, so sessions stop starting with "not found".
- Status: waiting for your sign-off.

## Scope
Template changes, the personal session-start message, and creating `~/glue/` on the personal PC.

## Out of scope
- Moving `.harness/` to `.glue/` (spec 012)
- Any board change

## Behaviour
- **Folder present.** Given `~/glue/standing-rules.md` exists, when a personal session starts, then the hook prints the profile and the standing rules, as today.
- **Folder missing.** Given `~/glue/` doesn't exist, when a personal or work session starts, then the hook prints the profile and `Glue folder not found at ~/glue/. Create it from the glue-files template in the harness-core plugin.` (wording #18).
- **Creating it.** When `~/glue/` is created from the template, then it holds `README.md`, `inbox.md`, `learnings.md`, `standing-rules.md`, and the folders `projects/`, `areas/`, `resources/`, `archive/`, `owl/`, `backups/`.

## Contracts
- `core/templates/glue-files/README.md`: title `# Glue`; adds lines for `owl/` (Owl's focus and sweep records when there is no board) and `backups/` (board backups before a migration).
- `core/templates/glue-files/standing-rules.md`: title `# Standing rules`, keeps `- UK spelling`.
- New `core/templates/glue-files/owl/.gitkeep` and `core/templates/glue-files/backups/.gitkeep`.
- `profiles/personal/hooks/hooks.json` and `profiles/work/hooks/hooks.json`: the missing-folder message above, word for word.

## Error and edge cases
- `~/glue/` exists but `standing-rules.md` doesn't: print the profile and `Glue: ~/glue/standing-rules.md not found. Standing rules not loaded.` (wording #19)
- Never create or overwrite files from the hook.

## Acceptance criteria
- AC-09.1 The template has the files and folders listed in Behaviour; `git grep -n "(work)" core/templates/` returns nothing.
- AC-09.2 Both profile hooks print the missing-folder message word for word when `~/glue/` is absent.
- AC-09.3 Both hooks print the standing-rules-missing message when the folder exists without `standing-rules.md`.
- AC-09.4 The hooks never write to disk.
- AC-09.5 `~/glue/` exists on the personal PC with the template's contents, and a new personal session shows no "not found" line. (Done by hand, with the device shell, after merge.)

## Test cases
| Layer | What | New tests |
|---|---|---|
| Shell | hook output in three states | T1–T3 |
| Hand check | personal PC folder | T4 |

- T1 → AC-09.2, AC-09.4: `HOME=$(mktemp -d)` then run each hook's command. Expect the message; the temp home stays empty.
- T2 → AC-09.3: create `$HOME/glue/` only. Expect the standing-rules message.
- T3 → AC-09.1: `find core/templates/glue-files` matches Behaviour.
- T4 → AC-09.5: on the personal PC, `ls ~/glue` shows the template; start a session.

## Files likely to change
- `core/templates/glue-files/README.md`, `core/templates/glue-files/standing-rules.md`, `core/templates/glue-files/owl/.gitkeep`, `core/templates/glue-files/backups/.gitkeep`
- `profiles/personal/hooks/hooks.json`, `profiles/work/hooks/hooks.json`, `CHANGELOG.md`

## Decisions
- Standing rules stay in the folder, loaded by the hook (by you)
- The hook prints how to create the folder but never creates it (agent recommendation, not yet confirmed)

## Your actions
- [ ] Choose wording rows 18–19
- [ ] Approve this spec (blocks build)
