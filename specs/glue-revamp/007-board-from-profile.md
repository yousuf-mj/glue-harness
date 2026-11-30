Glue quest: glue-007-board-from-profile
# 007 · Board address from the profile

Status: done
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.2, 3.3, 3.5, 7 step 1)
Depends on: none
Ships in: the 0.1.14 release (merges to `release/0.1.14`, not main; see README "Releasing")

## Summary
- Work notes can no longer reach the personal board: core skills read the board from the profile, and the work profile has none.
- With no board, skills never create or move tickets or write ticket keys; events go to `~/glue/inbox.md`.
- With no profile, a skill asks (or, unattended, writes nothing) instead of guessing.
- Builder agents get the profile in their prompt; a PR on a repo the profile doesn't list never reaches the board.
- Status: signed off 2026-11-30.

## Scope
Both profiles get a structured `## Glue` section. Every core skill that reads or writes the board, creates tickets or writes ticket keys follows the board rule (design 3.3), with the repo guard. Folder users read `folder:`. `orchestrate-build` passes the block to builders. The update script and command cover the personal plugin. A script checks core for board, Notion and personal repo names.

## Out of scope
- Owl (spec 008)
- Any renaming: names stay `harness-*`, `add-to-quest`, `quest`, `saga` (spec 012)
- Moving `.harness/` to `.glue/` (spec 012)

## Behaviour
- **Personal, board set.** Given the personal profile (`board: 74ef3f29-…`, `repos: yousuf-mj/playground-app, yousuf-mj/glue-harness`), when `add-to-quest` records "PR merged" for a PR in a listed repo, then it writes to that board exactly as today.
- **Work, no board.** Given `board: none`, when any skill reaches its "Tell Glue" step, then no board or Notion tool is called and one line is appended to `<folder>/inbox.md`: `- 2026-12-02 · PR merged: <ticket id or epic slug> · <PR link> (from add-to-quest)` (wording #11).
- **No tickets without a board.** Given `board: none`, then `write-spec`, `quick-spec`, `build-from-spec`, `quick-design`, `design-sync` and `roadmap` create no ticket, move no ticket, and write no `Glue quest:` or `glue:<id>` line. Existing lines are left alone.
- **Builder chats at work.** Given `board: none`, `orchestrate-build` counts the `inbox.md` merge line as "Glue has the merge event" when deciding whether to archive a builder chat.
- **No profile, person present.** Given the profile is missing (Contracts), when any of these skills needs the board, then it asks "Which profile applies: personal or work?" (wording #12) and writes nothing until answered.
- **No profile, unattended.** Same, in a builder agent or scheduled run: it writes nothing and puts `Glue not updated: no profile` (wording #13) in its final report.
- **Repo guard.** Given a board is set, when an event names a repo not in `repos:`, then with a person present it asks "<repo> isn't in this profile's repos. Record it on the board?" (wording #14); unattended it writes the `inbox.md` line instead. Events with no repo are not guarded.
- **Parked idea.** `sign-off` and `owl` park ideas through `add-to-quest` (board `dumps`, or `inbox.md` under `board: none`).
- **Builders.** `orchestrate-build` puts the active profile's whole `## Glue` block in every builder's prompt.
- **Missed updates.** Given `missed-updates: none`, `add-to-quest` sections 0a and 0b (Notion parking and catch-up) are skipped.
- **Folder users.** `journal`, `people` and `me` read the folder from `folder:` in `## Glue` (not `path:`); `me`'s "when Glue is a folder" means "when `folder:` is set".

## Contracts
`## Glue` section, one `key: value` per line; a missing key counts as unset:

```
## Glue
board: <artifact slug> | none
board.url: <link>                        # only when board is set
folder: ~/glue/
repos: <owner/name>, ...                 # comma-separated; may be empty
missed-updates: <Notion data source> | none
missed-updates.url: <Notion page link>   # only when missed-updates is set
```

- Personal: `board: 74ef3f29-ee4e-4a18-9987-c80792cc1b88`, `board.url: https://claude.ai/artifact/FSVjt7tWMt8kusiq46Kv7y`, `folder: ~/glue/`, `repos: yousuf-mj/playground-app, yousuf-mj/glue-harness`, `missed-updates: collection://41c69e9e-1be4-81b6-bb7a-000b29671d6d`, `missed-updates.url: https://app.notion.com/p/41c69e9e1be48178a0ecdcb040bbda1b`. Old `type:`/`path:` lines and `## Core version` go.
- Work: `board: none`, `folder: ~/glue/`, `repos:`, `missed-updates: none`. Old `type:`/`path:` lines and `## Core version` go.
- **Profile missing** = any of: no `## Glue` in context and not exactly one `profile-*` skill listed; two profiles listed; no `board:` key.
- `core/hooks/pull-core.sh` and `core/commands/update-harness.md` update `harness-core@harness`, `harness-work@harness` and `harness-personal@harness`; each fails silently when not installed.
- `scripts/check-names.sh [path ...]` (new). Default path: `core/`. Literal check: exits 1 and prints `file:line: text` for each line containing `74ef3f29`, `FSVjt7tWMt8kusiq46Kv7y`, `41c69e9e` or `yousuf-mj/`; else prints `check-names: ok` and exits 0. A path that doesn't exist prints `check-names: no such path: <path>` and exits 2 (build correction). `scripts/check-names.allow` lists exact `path:line-text` entries or exact file paths (one per line, no prefixes or globs) whose hits are ignored; it starts empty.

## Error and edge cases
- Board write fails and `missed-updates` is set: park in Notion as today (0a); Notion fails: `glue-pending/` file as today.
- Board write fails and `missed-updates: none`: one line `Glue not updated: <error>` (wording #15), plus the `inbox.md` line.
- `inbox.md` missing: create it with the line. Folder not reachable: `Glue folder not reachable` (wording #16) in one line; write nothing.
- `repos:` empty with a board set: every repo event is guarded.

## Acceptance criteria
- AC-07.1 Both profiles have a `## Glue` section with exactly the keys and values in Contracts, and no `type:`, `path:` or `## Core version`.
- AC-07.2 `scripts/check-names.sh` exists with the interface in Contracts; it fails on a seeded hit and passes on a clean tree. (It passes on `core/` once 008 is in; checked on the release PR.)
- AC-07.3 `add-to-quest` reads board, board link, `missed-updates` and its link from `## Glue`; with `board: none` it calls no board or Notion tool and appends the inbox line.
- AC-07.4 With the profile missing, asking and unattended behaviour is as in Behaviour, in `add-to-quest` and every skill under "No tickets without a board".
- AC-07.5 The repo guard behaves as in Behaviour.
- AC-07.6 Under `board: none`, the six skills in Behaviour create, move and key nothing.
- AC-07.7 `orchestrate-build` passes the `## Glue` block to builders and accepts the inbox merge line for archiving under `board: none`.
- AC-07.8 `sign-off`'s "Park ideas" and `add-to-quest`'s no-match slip go through the board rule.
- AC-07.9 `journal`, `people` and `me` read `folder:`.
- AC-07.10 `pull-core.sh` and `update-harness.md` include `harness-personal@harness`.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Script | `check-names.sh` | T1 |
| Hand check (skill prose) | board rule, guard, no-board skills | T2–T6 |

- T1 → AC-07.2: seed `74ef3f29` in a file in a temp copy of `core/`; expect exit 1 and the line; remove it; expect `check-names: ok`.
- T2 → AC-07.3, AC-07.9: work profile, ask `add-to-quest` to record "Note: test" for epic `test`; expect no board or Notion call and the line in `~/glue/inbox.md`; log a journal line; expect it in `~/glue/journal/`.
- T3 → AC-07.4: builder-style run with no profile; expect `Glue not updated: no profile` and no writes.
- T4 → AC-07.5: personal profile, "PR opened" for `yousuf-mj/other-repo`; expect wording #14.
- T5 → AC-07.6, AC-07.7: work profile, run `quick-spec` to its hand-off on a scratch repo; expect no `Glue quest:` line and no board call.
- T6 → AC-07.1, AC-07.10: `git grep -n "## Glue" profiles/`; `git grep -n "harness-personal@harness" core/`.

## Files likely to change
- `profiles/personal/skills/profile-personal/SKILL.md`, `profiles/work/skills/profile-work/SKILL.md`
- `SKILL.md` of `add-to-quest`, `sign-off`, `orchestrate-build`, `write-spec`, `quick-spec`, `build-from-spec`, `quick-design`, `design-sync`, `roadmap`, `journal`, `people`, `me` (all in `core/skills/`)
- `core/hooks/pull-core.sh`, `core/commands/update-harness.md`
- `scripts/check-names.sh`, `scripts/check-names.allow` (new)
- `README.md` (Profiles section), `CHANGELOG.md`

## Decisions
- `## Glue` format, the profile-missing rule and the no-board rules: approved design (by you)
- `yousuf-mj/glue-harness` in the personal `repos:`, so this project tracks itself (spec review, approved by you)
- Version bumps happen once, on the release PR (spec review, approved by you)

## Your actions
Nothing to action. Approved 2026-11-30.
