# Glue revamp round 1: rename and storage

2026-11-30 · Yousuf

## Summary
- Renames Glue's game words to Project / Epic / Ticket everywhere: skills, plugins and the board's stored data.
- Each profile says where its board and folder are, so work notes can never reach the personal board.
- The board's data is renamed once, with a checked backup and a rollback; `asks`, `owl` and `people` are never deleted.
- Owl keeps working at work, using files in `~/glue/`.
- Signed off 2026-11-30.

Status: approved (signed off 2026-11-30). Round 1 of the Glue revamp. Round 2 is Christine's features, already designed in "Glue revamp: design doc" (an earlier doc); it is updated to the new names before it is built.

## 1. Problem and goal

Round 1 makes Glue one plainly named system and stops work notes from ever reaching the personal board.

Problems today:

- **Gamified names everywhere.** `realm`, `saga`, `quest` and their relatives appear about 170 times in the core skills, and in the board's stored data.
- **Work can write to the personal board.** `add-to-quest` and `owl` in the core have the personal board's slug and a personal Notion fallback written into them. A skill finishing on the work PC sends work context there, which breaks the rule that work context stays in the company.
- **The personal folder doesn't exist.** The personal profile points at `~/glue/`, but it isn't on the PC, so every session starts with "not found".

Goal:

- "Glue" names the whole system: the plugins, the skills, the board and the local folder.
- Plain, Jira-style names everywhere, stored data included.
- Each profile says where its board and folder are. Core skills never name a board.

Non-goals this round:

- Christine's features: answering, pictures, offline answers, catch-up Finish and her access rules (round 2).
- A board for work. Work Glue stays local files, but the data model is ready if that changes.
- Moving the journal or people profiles onto the board. They stay in the folder, for speed and privacy.
- Changing how telemetry is recorded.

## 2. Glossary

Every stored name and every word in skills, chat and on the board uses the new names (decisions 30 Nov). Document ids do not change.

| Term | Meaning |
| --- | --- |
| Glue | The whole system: plugins, skills, board and folder |
| Board | The shared Glue artifact on claude.ai (slug `74ef3f29-ee4e-4a18-9987-c80792cc1b88`), retitled from "Glue Side Quests" to "Glue" |
| Folder | The private local Glue folder, `~/glue/` |
| Profile | `glue-personal` or `glue-work`: says where the board and folder are |

Stored names (the full field-by-field map is in the Appendix):

| Old | New | What it is |
| --- | --- | --- |
| `realms` / `realmId` / `realmIds` | `projects` / `projectId` / `projectIds` | A product or app |
| `sagas` / `sagaId` | `epics` / `epicId` | One feature moving through the pipeline |
| `quests` / `questId` | `tickets` / `ticketId` | One slice: one spec, one PR |
| `heroIds` | `assigneeIds` | Who's on a ticket |
| `heroName` (in `people`) | `displayName` | A board user's display name |
| `scrolls` | `docs` | Docs linked to a ticket |
| `trail` | `stageHistory` | Stages an epic has finished |
| `dumps` (items: slips) | `inbox` (one document per item) | Quick captures not sorted yet |
| `campfires/current` | `catchups/current` | The weekly catch-up |
| `forge` | `pullRequests` (one document per repo) | Open and merged PRs |
| `kind: 'realm' / 'saga' / 'quest'` (in `asks.blocks`, `owl/sweep-latest.stale`) | `'project' / 'epic' / 'ticket'` | What a link points at |
| `Glue quest: <id>` (spec first lines) | `Glue ticket: <id>` | Links a spec to its ticket. Skills read both forms and write only the new one. |
| `asks`, `owl`, `people`, `readyFor`, `state` | unchanged | Already plain. The status field stays called `state`. |

Ticket statuses (field `state`):

| Old | New | Set when |
| --- | --- | --- |
| `rumour` | `backlog` | An idea, not started |
| `planning` | `todo` | Planned, or its spec is approved (with `readyFor: build`) |
| `onquest` | `in_progress` | Being built: the build gate passed or a PR is open |
| `ready` | `ready_to_release` | Its PR has merged, waiting for a deploy |
| `done` | `done` | Deployed |
| `abandoned` | `wont_do` | Dropped |

Forward-only order: `backlog < todo < in_progress < ready_to_release < done`. A ticket never moves backwards, and `wont_do` is never touched.

Today `ready` means two things: spec approved, and PR merged. From now on they are separate. Each place that sets or reads a status changes like this:

| Where | Today | From now on |
| --- | --- | --- |
| `write-spec`, `quick-spec`: spec approved | `ready` | `todo` with `readyFor: build` |
| `write-spec` stage finished, `add-to-glue` stage check | "all spec quests ready or done" | every spec ticket has `readyFor: build`, or is `in_progress`, `ready_to_release` or `done` |
| `build-from-spec`: the build gate | `onquest` | `in_progress` |
| `add-to-glue` and catch-up: PR opened | `onquest` | `in_progress` |
| `add-to-glue` and catch-up: PR merged | `ready` | `ready_to_release` |
| `add-to-glue` and catch-up: deploy succeeded | `ready` + merged → `done` | `ready_to_release` + merged → `done` |
| `roadmap` mapping | draft = planning, ready = ready, in progress = onquest | draft = `todo`, approved = `todo` + `readyFor: build`, in progress = `in_progress`, done = `done` |
| `owl` sweep: stale | `rumour` or `planning`, 14+ days idle | `backlog`, or `todo` with `readyFor` empty, 14+ days idle |
| `owl` Finish first | `ready`, or an open PR | `todo` with `readyFor: build`, `in_progress`, `ready_to_release` |

The migration maps existing `ready` tickets by their PR: `pr.state: merged` becomes `ready_to_release`; `pr.state: open` becomes `in_progress`; no PR becomes `todo` with `readyFor: build`.

Other names: `add-to-quest` becomes `add-to-glue`. Plugins `harness-core`, `harness-personal` and `harness-work` become `glue-core`, `glue-personal` and `glue-work`. The marketplace `harness` becomes `glue`, and the folder's script copies move from `~/glue/.harness/` to `~/glue/.glue/`. The profile's realm · saga · quest vocabulary line is removed.

## 3. Design

Glue has two parts. The profile says where each one is, and core skills read only the profile.

### 3.1 Board and folder

| Part | Personal | Work | Holds |
| --- | --- | --- | --- |
| Board (shared, artifact database) | Glue board | none | `projects`, `epics`, `tickets`, `asks`, `inbox`, `catchups`, `pullRequests`, `owl`, `people` |
| Folder (private, local files) | `~/glue/` on the personal PC | `~/glue/` on the work PC | `standing-rules.md`, `journal/`, `resources/people/`, `learnings.md`, `inbox.md`, `owl/`, `telemetry/`, `backups/`, `.glue/` |

The journal and people profiles stay in the folder: a log is a one-second append, and only Yousuf reads them (decision 30 Nov). Standing rules stay in the folder because the session-start hook reads them with a shell command and can't reach the board.

### 3.2 Profile format

Each profile's `## Glue` section replaces today's free-text `type:` and `path:` lines:

```
## Glue
board: <artifact slug> | none
board.url: <link> (only when board is set)
folder: ~/glue/
repos: <owner/name>, ... (repos owl and add-to-glue may read)
missed-updates: <Notion data source> | none
```

- **glue-personal:** `board: 74ef3f29-ee4e-4a18-9987-c80792cc1b88`, `folder: ~/glue/`, `repos: yousuf-mj/playground-app, yousuf-mj/glue-harness`, `missed-updates: collection://41c69e9e-1be4-81b6-bb7a-000b29671d6d`.
- **glue-work:** `board: none`, `folder: ~/glue/`, `repos:` (empty for now), `missed-updates: none`.

**Which profile is active.** In Claude Code, the profile plugin's session-start hook prints it, so it's in context. In the Claude app there's no hook, so a skill loads the one `profile-*` skill the session lists. If both `profile-personal` and `profile-work` are listed, or neither is, the profile counts as missing (3.3 step 2). Each machine and each claude.ai account installs exactly one profile plugin.

**Builder agents** don't see the main session's hook output. `orchestrate-build` copies the profile's `## Glue` block into every builder's prompt. Any other spawned agent without the block in its prompt loads the single listed `profile-*` skill, and if it can't, it counts as profile missing.

### 3.3 Finding the board

Every core skill that reads or writes the board follows one rule. That means `add-to-glue`, `owl`, and every skill that parks an idea or hands off to them.

1. Read the active profile's `## Glue` section.
2. **Profile missing:** no profile, two profiles, no `## Glue` section, or a `## Glue` section with no `board:` key.
   - With a person present: stop and ask which profile applies.
   - Unattended (builder agents, scheduled runs, owl's unattended mode): write nothing anywhere and say "Glue not updated: no profile" in the final report.
   - Never default to any board or Notion database.
3. **`board: none`:** make no board or Notion calls.
   - `add-to-glue` appends one line to `<folder>/inbox.md`: `- YYYY-MM-DD · <event>: <epic slug or ticket id> · <links> (from add-to-glue)`. This matches the journal's open-loop lines in the same file.
   - Parked ideas (from `owl` and `sign-off`) go through `add-to-glue`, so they land in `inbox.md` too.
   - `owl` keeps its focus and sweep records as files in `<folder>/owl/` (`focus-YYYY-MM-DD-N.md`, `sweep-latest.md`), with the same fields as the board documents. Its sweep reads only the folder and `repos`.
4. **`board: <slug>`:** use that slug with the board tools, as `add-to-quest` does today.
5. **Board write fails:** park the update in `missed-updates` (today's section 0a) if it is set. Otherwise say so in one line and append the line from step 3. The catch-up of parked updates (today's section 0b) runs only when `missed-updates` is set.

Writing to the folder:

- **Claude Code:** write the folder path directly.
- **Claude app:** use the device shell on the connected folder (`$HOME/mnt/glue/`), as `journal` does. If it isn't connected, say so in one line and write nothing.

No board slug, board link, Notion id or personal repo name appears anywhere in `glue-core`. They live only in `glue-personal`.

**Repo guard.** An event about a repo (a PR, a spec, a deploy) reaches the board only if that repo is in the profile's `repos:`. If it isn't, ask when a person is present. Unattended, write the `inbox.md` line instead. Events with no repo (a chat note, a parked idea) are not guarded. This is a second lock against work reaching the personal board, on top of separate accounts.

**Rules under `board: none`**, for every skill:

- No `Glue ticket:` or `glue:<id>` lines are written, and no tickets are created or moved. Existing lines are left alone.
- `orchestrate-build` counts an `inbox.md` line for the merge as "Glue has the merge event", so builder chats can still be archived.
- **Owl's focus** reads `<folder>/inbox.md`, today's and yesterday's journal, and `<folder>/owl/`. If `repos:` is empty, it skips repo checks and says "no repos set" once.
- **Owl's records** are Markdown files with YAML front matter, holding the same fields as the board documents: `owl/focus-YYYY-MM-DD-N.md` and `owl/sweep-latest.md`. The latest focus is the file with the highest date and number.
- **Owl's hand-off checklist** keeps the rows about docs, the repo and branches, and drops the rows that need the board (an epic with a stage step, one ticket per spec, Glue fields).

### 3.4 Skills

- `add-to-quest` is renamed `add-to-glue`: its folder, `name`, description, and the triggers "add to glue" and "update Glue". Its "Words: realm = …" line goes. Its events, keys and forward-only rules stay, written with the new names and statuses (section 2).
- **Spec and PR keys:** `write-spec`, `quick-spec` and `build-from-spec` write `Glue ticket: <id>`. Every reader accepts both `Glue ticket:` and `Glue quest:`, plus `glue:<id>` in PRs, so existing specs keep their tickets. Readers are `add-to-glue`, `build-from-spec`, `owl` and the catch-up task.
- **Statuses:** a spec approval sets `state: todo` with `readyFor: build`. Only a merged PR sets `ready_to_release`.
- Every "Tell Glue" section calls `add-to-glue`. Every mention of the old names is rewritten.
- `owl` reads the board, the repos and the Notion source from the profile (3.3), and uses the new collection names.
- **Folder users** read `folder:` from `## Glue` and use `<folder>/.glue/` for script copies: `me`, `journal`, `people`, `mark.py` and `telemetry_report.py` (their version line becomes `glue-scripts-version`). `telemetry.py` keeps reading `GLUE_DIR`, defaulting to `~/glue`.
- `glue-personal` loses its Vocabulary and Core version lines.

### 3.5 Plugins and updates

- Plugins are renamed `glue-core`, `glue-personal` and `glue-work`, and the marketplace `harness` becomes `glue`. `glue-core` starts at 0.2.0.
- The update script and command update all three plugins: core, personal and work. Each update to a profile plugin bumps its version, because `claude plugin update` ignores an unchanged version.
- A renamed plugin can't be reached by the old update command, so each machine switches by hand once: remove `harness-*`, add `glue-*`, restart. Until then, a machine stays on `harness-*` 0.1.14 and its update fails silently. That's safe, because the board fix ships in 0.1.14 (section 7).
- The repo keeps a `v0.1.14` git tag, so `harness-*` can be reinstalled for a rollback after the marketplace is renamed.
- The "Core version" line goes: the update script never checked it.
- The `glue-personal` session-start hook prints the profile, then `~/glue/standing-rules.md` if it exists. If the folder is missing it prints "Glue folder not found at ~/glue/. Create it from the glue-core template."
- The folder template drops "(work)" from its README and `standing-rules.md` titles, so one template serves both profiles.

**Where each setup gets its plugins.** The personal setup installs from the `glue-harness` marketplace on the claude.ai account. That covers chat, and the plugins sync into Claude Code as `<name>@synced`, so the local `claude plugin update` commands don't apply to it. The work PC installs from the repo with `claude plugin install`, and the update script serves it. The folder template gains an empty `backups/` folder.

### 3.6 Migration of the board's data

The board's data is renamed in place, with a backup first (decision 30 Nov). The migration is a runbook, `glue-core/migrations/2026-12-rename.md`, that a Claude session follows with the board's database tools. A shell script can't reach the board. The field-by-field map is in the Appendix.

**Before the first run** (a precondition of slice 3):

- Capture the current page code with the artifact's `read_file` (it reads one file at a time; `index.html` is 993 lines), and its database rules with `db_rules_get`. Save both next to the runbook.
- If the rules or the page's database declaration name collections, publish a page version that declares both the old and new names before the migration, so no rename write is refused.

**Collections that move** (`realms`, `sagas`, `quests`, `dumps`, `forge`, `campfires`) are copied to their new name and then deleted. **Collections that keep their name** (`asks`, `owl`, `people`) are updated in place and **never deleted**. Their documents stay where they are, with only the fields in the Appendix changed.

1. **Backup.**
   - File: `~/glue/backups/board-74ef3f29-before-rename-<YYYYMMDD-HHMM>.json`, as `{collection: [{id, data, version}]}`, covering every collection, both kinds.
   - Create `~/glue/backups/` if it doesn't exist. Write it to `<name>.json.tmp` first. Re-read the file and check that its per-collection counts and document versions match a fresh read of the board. Only then rename it to `.json`. A failed check deletes the `.tmp` and stops the run.
   - A completed backup is never overwritten.
   - Step 2 refuses to start unless a completed backup exists for this board slug, taken after the parked updates were cleared (section 7, step 3.2). Test-copy backups carry the test copy's slug, so they can never stand in for the real one.
2. **Rename collections that move.** For each document in `realms`, `sagas`, `quests`, `dumps`, `forge` and `campfires`:
   - **The new collection has no document with that id:** write it there with the Appendix's renames, then delete the old document.
   - **The new collection already has it, and the old document is unchanged since the backup** (same `version`): this is a re-run after a stop halfway. Delete the old document.
   - **The new collection already has it, but the old document changed after the backup:** someone wrote with old names during the release. Stop and list these documents. Never delete them. A person decides, field by field, what to keep.
3. **Update collections that keep their name.** For each document in `asks`, `owl` and `people`, merge only the Appendix's changes with `ifVersion`: `blocks.kind`, focus `questId` and `sagaId`, `stale[].kind`, `finishFirst[].state`, and `heroName`. On a version conflict, re-read it and apply again once. A document already in the new form is skipped.
4. **Verify.**
   - `realms`, `sagas`, `quests`, `dumps`, `forge` and `campfires` are empty.
   - `asks`, `owl` and `people` have the same document count as the backup.
   - Counts in each new collection match the backup counts of its old collection.
   - Every id field in the Appendix points at a document that exists.
   - No `state`, `kind`, `movedBy` or `finishFirst` value, and no field name, still uses an old word.

**Restore** (rollback), the runbook's last section:

1. Export the current board to `board-74ef3f29-before-restore-<YYYYMMDD-HHMM>.json`, the same way as step 1.
2. List every document that is newer than the backup or missing from it.
3. Delete the documents in the moved-to collections (`projects`, `epics`, `tickets`, `inbox`, `pullRequests`, `catchups`), and write each backup document back to its old collection.
4. For `asks`, `owl` and `people`, merge the backup's old field values back in place. They are not deleted.
5. Reverse-map the newer documents from step 2 into the old names and write them, so no work done after the migration is lost.

**Test copy:** a throwaway artifact that publishes the captured page code, so it declares the same database. The runbook takes a test backup of it, loads the real board's data into it, then migrates, verifies and restores there first.

The page is republished straight after the rename. It reads only the new names, with plain labels: Project, Epic, Ticket, Inbox, Catch-up and Pull requests. It gains none of round 2's features.

Page labels (wording rows 1–7 in `glue-revamp-wording.md`):

| Stored | On screen |
| --- | --- |
| `backlog` / `todo` / `in_progress` / `ready_to_release` / `done` / `wont_do` | Backlog / To do / In progress / Ready to release / Done / Won't do |
| `assigneeIds` | Assignees |
| `docs` | Docs |
| `stageHistory` | Stages done |
| `displayName` | Name |
| `readyFor: build` | Ready to build |

The page writes only new names and values: `state`, `movedBy.from` and `movedBy.to`, `kind`, `displayName`, and the new collections. That covers dragging cards, Undo, sorting the inbox and editing people. It never writes an old one.

Anyone, or any session, that writes to the board during release day using the old names is covered in section 3.7.

### 3.7 Other writers

These write to the board with the old names. All of them are switched or stopped on release day:

- **Scheduled task "Glue catch-up"** (daily 18:46): writes `forge`, `quests` and `sagas`, matching `Glue quest:` and `quest:<id>`. Its prompt is rewritten to the new names, accepting both key forms.
- **Scheduled task "Owl weekly sweep"** (Mondays 08:43): reads `quests` and `sagas`, and writes `owl/sweep-latest`. Its prompt is rewritten to the new names.
- **Parked updates:** Notion rows with Status Waiting, and any `glue-pending/` files. These are cleared before the backup.
- **The board page itself:** any open tab running the old page code writes old names until it is reloaded.
- **Sessions with the old skills:** the personal PC until it switches, any claude.ai account with the skills uploaded, and any chat already open.

The freeze on release day:

- Tell Christine not to use the board until you say it's done.
- Close or reload every open board tab.
- Start no Claude sessions from step 3.1 until step 3.6 is finished.
- Publish the new page straight after verify, before anything else.

### 3.8 Failure handling

| Failure | Behaviour |
| --- | --- |
| Profile missing | With a person: stop and ask. Unattended: write nothing and report it. |
| Board write fails (personal) | Park in Notion missed updates, as today |
| Notion also fails (personal) | `glue-pending/` file, as today |
| Folder missing or not connected | One line saying so, with how to create or connect it. Folder writes are skipped. |
| Backup check fails | The `.tmp` file is deleted and the run stops before anything is renamed |
| Migration stops halfway | Re-run the runbook. It keeps the completed backup and deletes only old documents unchanged since it. |
| An old document changed after the backup | The run stops and lists it. Nothing is deleted. A person decides what to keep. |
| A writer uses old names after the rename | A later verify finds a moved collection non-empty. Run step 2 for those documents (changed ones stop for a person), then switch the writer. |
| Old update command after the rename | Fails silently. The machine stays on 0.1.14 until switched by hand. |

## 4. Modules affected

| Module | Change |
| --- | --- |
| Plugin manifests and marketplace | Renamed to `glue-*` and `glue`. `glue-core` 0.2.0. Profile plugins get a version bump with every change. |
| `hooks/pull-core.sh`, `commands/update-harness.md` | Update all three plugins (personal included), with the new names |
| `skills/add-to-quest` | Becomes `skills/add-to-glue`. Profile rule (3.3), both key forms, new statuses. |
| `skills/owl` | Board, repos and Notion source from the profile. Folder records under `board: none`. Parks ideas through `add-to-glue`. |
| `skills/sign-off` | Parks ideas through `add-to-glue` |
| `skills/write-spec`, `quick-spec`, `build-from-spec`, `roadmap` | Write `Glue ticket:`. Spec approved sets `todo` with `readyFor: build`. |
| `skills/me`, `journal`, `people` | Read `folder:` and use `.glue/` |
| `hooks/mark.py`, `telemetry_report.py` | `glue-scripts-version`, `.glue/` |
| Every other core skill | Old names rewritten |
| `profile-personal` and its hook | `## Glue` section; Vocabulary and Core version lines removed; new folder message |
| `profile-work` (in `glue-work`) | `## Glue` section with `board: none` |
| `templates/glue-files/` | README and `standing-rules.md` titles drop "(work)" |
| `migrations/2026-12-rename.md` (new) | The migration runbook (3.6) |
| `scripts/check-names.sh` (new) | The static check (6) |
| Glue board page and data | New names and plain labels, retitled "Glue"; data renamed (3.6) |
| Scheduled tasks "Glue catch-up" and "Owl weekly sweep" | Prompts rewritten to the new names (3.7) |
| Notion "Glue missed updates" | `Event` option "New quest" becomes "New ticket" |
| `skills/orchestrate-build` | Passes the profile's `## Glue` block into each builder's prompt. Under `board: none`, an `inbox.md` merge line counts as Glue having the merge event. |

## 5. Success criteria

- `scripts/check-names.sh` passes on `glue-core`.
- `glue-core` contains no board slug, board link, Notion id or personal repo name. They appear only in `glue-personal`.
- With the work profile, no core skill makes a board or Notion call. `add-to-glue` and parked ideas write to `~/glue/inbox.md`, and `owl` writes to `~/glue/owl/`.
- With no profile, or two, a skill with a person present stops and asks, and an unattended run writes nothing and reports it.
- After the migration, every old collection is empty, counts match the backup, and no id field points at a missing document.
- A spec carrying `Glue quest: <id>` still finds its ticket after the rename.
- The board page and both scheduled tasks use only the new names.
- A new session on the personal PC loads the standing rules, with no "not found" message.
- A PR on a repo not in `repos:` never reaches the board.
- A builder agent started by `orchestrate-build` on the personal PC updates the board, and one on the work PC doesn't.
- No skill, task or page writes an old status. Tickets that were `ready` with an open PR show as In progress after the migration.
- On the work PC, owl's focus and sweep read and write only `~/glue/` files.

## 6. Testing approach

- **Static check** (`scripts/check-names.sh`, run before every release):
  - A case-insensitive whole-word search of `glue-core` for `realms?`, `sagas?`, `quests?`, `rumour`, `onquest`, `campfires?`, `dumps`, `scrolls`, `heroIds`, `heroName` and `forge`.
  - A literal search for the board slug, board link, Notion ids and `yousuf-mj/`.
  - It fails on any hit not listed in `scripts/check-names.allow`. That file allows only `migrations/2026-12-rename.md`, the `Glue quest:` reader lines and `json.dumps`.
- **Migration:** run the runbook on the test copy (3.6), including a deliberate stop halfway and a re-run. Then run the restore and check the copy matches the backup.
- **Skill dry runs:** run `add-to-glue` events (stage finished, PR opened, PR merged, note) against the test copy with the personal profile. Repeat with the work profile, and with no profile, unattended. The work runs must make no board or Notion calls.
- **Page:** open the migrated test copy and check every screen shows the new labels and loads existing projects, epics, tickets and pull requests.

## 7. Rollout and rollback

The board fix ships first, on the old names, so both machines get it through the normal update before anything is renamed.

1. **0.1.14, old names:**
   - Release `harness-personal` and `harness-work` first, with bumped versions and their `## Glue` sections. Then release `harness-core` 0.1.14, so a profile always has its `board:` key before the new core rule arrives.
   - **Personal (claude.ai account):** on claude.ai, open Customize > Plugins, select the `glue-harness` marketplace and choose **Check for updates**, or turn on **Sync automatically**. The plugins update in chat, and sync into Claude Code at its next start. Run `/reload-plugins` in any open Claude Code session.
   - **Work PC:** run `claude plugin update harness-work@harness` and `claude plugin update harness-core@harness` once by hand, then restart. Today's `/update-harness` already covers both.
   - **Clean up:** delete the 19 disabled standalone skills on claude.ai (Customize > Skills), including the old `add-to-quest`.
   - **Check:** a work chat makes no board call.
2. **Folder:** create `~/glue/` on the personal PC from the template, including `backups/`.
3. **Release day, personal only, in this order** (the freeze in 3.7 runs from step 3.1 to step 3.6):
   1. Tell Christine the board is frozen. Pause the two scheduled tasks. Close or reload every open board tab.
   2. Clear parked updates: apply every Notion Waiting row and `glue-pending/` file to the board.
   3. Take and check the backup, then migrate and verify (3.6). Stop here if any document is listed as changed.
   4. Republish the page straight away.
   5. Release `glue-*` 0.2.0: push the renamed plugins and marketplace to the repo.
   6. **Switch the personal account:**
      - On claude.ai, choose **Check for updates** on the `glue-harness` marketplace.
      - Install `glue-core` and `glue-personal` from it.
      - Open `harness-core` and `harness-personal` under Customize > Plugins and select **Remove**. Removing them on claude.ai also removes them from Claude Code.
      - In Claude Code, run `/reload-plugins` and check that `claude plugin list` shows only `glue-core@synced` and `glue-personal@synced`.
   7. Run verify again, then rewrite both task prompts to the new names and turn them back on. Lift the freeze.
   8. Next morning, and again one week later: run verify, and check the catch-up wrote only `pullRequests`, `tickets` and `epics`.
4. **Work PC, when convenient:**
   - `claude plugin marketplace update harness`, then `claude plugin install glue-core@glue` and `glue-work@glue`, then `claude plugin uninstall harness-core@harness` and `harness-work@harness`, then restart. If the marketplace name changed, add it again first with `claude plugin marketplace add yousuf-mj/glue-harness`.
   - Create `~/glue/owl/`, and move `~/glue/.harness/` to `~/glue/.glue/`.
   - Until then it stays on 0.1.14, which already has the board fix.

**Rollback:**

1. Pause both tasks.
2. Restore the previous page version from the artifact's history.
3. Run the runbook's restore.
4. Reinstall `harness-*` from the `v0.1.14` tag.
5. Put back the old task prompts.

## 8. Proposed slicing

1. **Board from the profile** (0.1.14, old names):
   - `## Glue` sections in both profiles, with version bumps.
   - The update script and command cover the personal plugin.
   - The 3.3 rule in `add-to-quest`, `owl` and `sign-off`.
   - Hardcoded slug, Notion id and repo removed. The repo guard. The `## Glue` block passed to builders.
   - `owl` folder records under `board: none`.
   - The literal part of the static check.
2. **Glue folder:** template titles, the new session-start message, `~/glue/` created on the personal PC.
3. **Migration runbook:** backup, rename, verify, restore. Tested on the test copy, including a re-run.
4. **Page:** new names and plain labels, retitled "Glue". No round 2 features.
5. **Core rename:**
   - Skills rewritten, with both key forms and the split statuses.
   - `add-to-glue`, `.glue/`, and the folder users reading `folder:`.
   - Plugins and marketplace renamed, 0.2.0, `v0.1.14` tag.
   - The whole-word part of the static check.
6. **Release day** (section 7, step 3): slices 3 to 5 go live together, with both task prompts rewritten.
7. **Round 2 doc:** update the earlier design doc to the new names.

## 9. Open questions

None. Resolved on 30 Nov:

- **Work tracking** is out of scope here. It's designed later, on the work profile.
- **Installing on claude.ai:** the personal plugins come from the `glue-harness` marketplace on the claude.ai account and sync into Claude Code from there. Install the new plugins and remove the old ones on claude.ai (section 7). Removing a plugin on claude.ai also removes it from Claude Code.
- **Backup folder:** the template includes `backups/`, and the runbook creates it if it's missing. The personal PC must be on and linked on release day.

## Appendix: field map

Built from the board's stored documents on 30 Nov. Document ids don't change. Fields not listed keep their name and value.

| Old collection | New collection | Renamed fields | Mapped values |
| --- | --- | --- | --- |
| `realms` | `projects` | none (keeps `name`, `color`, `order`, `main`, `parked`, `parkedAt`, `repos`, `createdAt`) | none |
| `sagas` | `epics` | `realmId` → `projectId`, `trail` → `stageHistory` | `stage` values unchanged |
| `quests` | `tickets` | `realmId` → `projectId`, `sagaId` → `epicId`, `heroIds` → `assigneeIds`, `scrolls` → `docs` | `state` and `movedBy.from` / `movedBy.to` by the status table; `ready` by `pr.state` (section 2). `applied` keys unchanged. |
| `dumps` | `inbox` | none (one document per item: `text`, `by`, `at`, `source`, `status`, `chip`, `results`) | `chip.options` hold ticket ids, which are unchanged |
| `forge` | `pullRequests` | `realmIds` → `projectIds`; in each `open[]` and `merged[]` entry, `questId` → `ticketId` | none |
| `campfires` | `catchups` | none (empty on 30 Nov) | none |
| `asks` | `asks` | `blocks` keeps its fields | `blocks.kind`: `realm` → `project`, `saga` → `epic`, `quest` → `ticket` |
| `owl` | `owl` | in `focus-*`: `questId` → `ticketId`, `sagaId` → `epicId` | in `sweep-latest`: `stale[].kind` as for `asks`; `finishFirst[].state` by the status table |
| `people` | `people` | `heroName` → `displayName` | none |

Verify checks these id fields: `projectId`, `epicId`, `ticketId`, `projectIds[]`, `pullRequests.open[].ticketId`, `pullRequests.merged[].ticketId`, `owl` focus `ticketId` and `epicId`, `asks.blocks.id`, and `inbox.chip.options[]`. Null is allowed.

## Changes from spec review (2026-11-30, approved by you)
- 0.1.14 ships from a `release/0.1.14` branch in one release PR, so profiles and core arrive together; merging to main is releasing.
- Folder users (`journal`, `people`, `me`) read `folder:` from 0.1.14 (spec 007), not 0.2.0.
- The personal `repos:` includes `yousuf-mj/glue-harness`.
- Migration captures, backups and the built page stay in `~/glue/backups/`; only the runbook and its script are in `glue-core`.
- The backup and restore are checked by a script, field by field; restore keeps work done after the migration.
- Rollback on claude.ai reverts the 0.2.0 merge and bumps `harness-*` to 0.1.15 (claude.ai can't install from a tag); the page is rolled back by republishing the captured page.
- `harness` is not in the word check.

## Decisions
- Full rename of stored data to Project / Epic / Ticket: the same model works if work gets a board later; Christine knows Jira (by you)
- Journal, people and standing rules stay in `~/glue/`: speed and privacy (by you)
- Round 1 is rename and storage; Christine's features move to round 2: she isn't using the board yet (by you)
- Rename in place with a checked backup; `asks`, `owl` and `people` updated in place, never deleted (by you)
- Owl at work keeps focus and sweep records as files (by you)
- Personal plugins are installed and removed on claude.ai (agent recommendation, confirmed by you)

## Your actions
Nothing to action. Approved to continue to write-spec.
