# Glossary

- **Glue:** the whole system: the plugins (`glue-core`, `glue-personal`, `glue-work`), the skills, the board and the folder.
- **Board:** the shared Glue artifact on claude.ai, named by the personal profile's `board:`. Work has no board (`board: none`).
- **Folder:** the private local Glue folder, `~/glue/`, named by the profile's `folder:`. Script copies live in `~/glue/.glue/`.
- **Core:** the shared skills and files in `glue-core` that know nothing about where they run or which company they're used at.
- **Profile:** a small plugin (`glue-personal` or `glue-work`) whose skill `profile-<name>` tells the core where the board and folder are, where docs are published and who signs off. One per setup.
- **Lite profile:** `glue-lite`, the profile plugin for anyone new. It holds no personal details: it finds the person's `Glue profile` page in their own Notion, and runs first-time setup when there isn't one.
- **Light mode:** `mode: light` in a profile. Only Owl, brain dump, writing and the skills they need run, in a short form.
- **Tracker:** the Notion task list named by `tasks.tracker`, one row per task. It replaces the board and `inbox.md` for people who use `tasks: notion`.
- **Learning:** one line in `learnings.md` recording a correction, a note or an estimate against its actual.
- **Process log:** one page per epic that tells how the work got made, from discover to ready for build. The design retro reads it.
- **Standing rule:** a learning that repeated and was approved. It applies to every future run of that setup.
- **Promotion:** moving a learning up a level: learning → standing rule (local) or skill edit (through retro, in its PR), or standing rule → core change (GitHub, with a scrub check). Each needs the user's yes.
- **Boundary rule:** something may go to GitHub only if it would make sense at any company.
- **`me` (skill):** how Glue works with whoever is using it. Their own preferences are in the profile's `## Reading`.
- **Verify skill:** a repo's own skill at `.claude/skills/verify-<app>/`, written by `make-verify`, that says how to launch, health-check, drive and tear down the app and what counts as proof.
- **Feature map:** the `features/` folder of a verify skill: one file per user-facing feature, saying how to reach it, how to drive it and what proves it works.
- **Doctor:** a verify skill's read-only check that a running instance is worth driving.
- **Evidence commit:** a commit on a PR's branch holding only the redacted `.verify-evidence/` folder, removed by the next commit. The PR embeds its files by SHA and is squash-merged, so they never reach main.
- **Fresh reviewer:** a reviewer subagent with no memory of the conversation. It sees only the files it is given, so it doesn't share the lead agent's blind spots.
- **Lead agent:** the long-lived session that holds the context, plans the work and triages review findings.
- **Review skills:** `review-doc` (design docs, specs, shape pitches and plans), `review-design` (one design stage or the whole design) and `review-code` (a code diff). Each runs fresh reviewers, then triages with the user.
- **Triage:** the lead agent sorts each review finding into MISREAD (wrong only because the input was unclear: fix the input, drop the finding; checked first), FIX, CONTEST or ASK.
- **Severity:** blocker, major or nit. Glue uses no other labels.
- **Hand-back note:** up to 6 lines a pipeline skill writes when it finishes (stage, project and epic, outputs, open questions, lens, hint). `fox` turns it into next-step options.
- **Lens:** the view Fox takes at a hand-off: product, design or engineering. Each has one playbook.
- **Playbook:** a file of short, sourced principles with fixed IDs (`P4`, `E7`), each saying what the skill does. Fox has three and Owl has one.
- **Noticed, not touching:** out-of-scope things a builder spots during a build. They go in a PR list, not the diff.

## Vocabulary
Plain, Jira-style names, in skills, chat and stored data. No playful or themed wording.
- **project:** a product or app (`projects`, `projectId`)
- **epic:** one feature moving through the pipeline (`epics`, `epicId`, `stageHistory`)
- **ticket:** one slice: one spec, one PR (`tickets`, `ticketId`, `assigneeIds`, `docs`)
- **inbox:** quick captures not sorted yet (`inbox` on the board, `inbox.md` in the folder)
- **pull requests:** open and merged PRs (`pullRequests`)
- **catch-up:** the weekly catch-up (`catchups`)
- **ticket statuses** (field `state`): `backlog` < `todo` < `in_progress` < `ready_to_release` < `done`, forward only; `wont_do` is never touched. A spec approval sets `todo` with `readyFor: build`; only a merged PR sets `ready_to_release`.
- **ticket key:** `Glue ticket: <id>` on a spec's first lines, `glue:<id>` in a PR.
