Glue quest: glue-007-board-from-profile
# 007 · Board address from the profile

Status: draft
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.2, 3.3, 3.5, 7 step 1)
Depends on: none
Ships in: harness-core 0.1.14, harness-personal 0.1.1, harness-work 0.1.6 (old names)

## Summary
- Work notes can no longer reach the personal board: core skills read the board from the profile, and the work profile has none.
- With no profile, a skill asks (or, unattended, writes nothing) instead of guessing.
- Builder agents get the profile in their prompt, so their board updates still work.
- A PR on a repo the profile doesn't list never reaches the board.
- Status: waiting for your sign-off.

## Scope
Both profiles get a structured `## Glue` section. `add-to-quest` and `sign-off` find the board only through it (design 3.3), with the repo guard. `orchestrate-build` passes the block to builders. The update script and command cover the personal plugin. A script fails the release if core names a board, Notion source or personal repo.

## Out of scope
- Owl's changes (spec 008)
- Any renaming: names stay `harness-*`, `add-to-quest`, `quest`, `saga` (spec 012)
- The folder template (spec 009)

## Behaviour
- **Personal, board set.** Given the personal profile is active with `board: 74ef3f29-…` and `repos: yousuf-mj/playground-app`, when `add-to-quest` records "PR merged" for a PR in `yousuf-mj/playground-app`, then it writes to that board exactly as today.
- **Work, no board.** Given the work profile (`board: none`), when any skill reaches its "Tell Glue" step, then no board or Notion tool is called, and one line is appended to `~/glue/inbox.md`: `- 2026-12-02 · PR merged: <ticket id or epic slug> · <PR link> (from add-to-quest)` (wording #11).
- **No profile, person present.** Given no `## Glue` section is in context and no single `profile-*` skill is listed, when `add-to-quest` runs, then it asks "Which profile applies: personal or work?" (wording #12) and writes nothing until answered.
- **No profile, unattended.** Same, but in a builder agent or scheduled run: it writes nothing and puts `Glue not updated: no profile` (wording #13) in its final report.
- **Repo guard.** Given the personal profile, when an event names a repo not in `repos:`, then with a person present it asks "<repo> isn't in this profile's repos. Record it on the board?" (wording #14); unattended it writes the `inbox.md` line instead.
- **Parked idea.** Given any profile, when `sign-off` parks an idea, then it goes through `add-to-quest` (board `dumps` when a board is set, `inbox.md` when `board: none`).
- **Builders.** Given `orchestrate-build` starts a builder, then the builder prompt contains the active profile's whole `## Glue` block.
- **Missed updates.** Given `missed-updates: none`, then sections 0a and 0b of `add-to-quest` (Notion parking and catch-up) are skipped.

## Contracts
`## Glue` section, one `key: value` per line; a missing key counts as unset:

```
## Glue
board: <artifact slug> | none
board.url: <link>            # only when board is set
folder: ~/glue/
repos: <owner/name>, ...     # comma-separated; may be empty
missed-updates: <Notion data source> | none
```

- `profiles/personal/skills/profile-personal/SKILL.md`: `board: 74ef3f29-ee4e-4a18-9987-c80792cc1b88`, `board.url: https://claude.ai/artifact/FSVjt7tWMt8kusiq46Kv7y`, `folder: ~/glue/`, `repos: yousuf-mj/playground-app`, `missed-updates: collection://41c69e9e-1be4-81b6-bb7a-000b29671d6d`. The Notion page link for missed updates moves here from `add-to-quest`. The old `type:`/`path:` lines and the `## Core version` section go.
- `profiles/work/skills/profile-work/SKILL.md`: `board: none`, `folder: ~/glue/`, `repos:`, `missed-updates: none`. Old `type:`/`path:` lines and `## Core version` go.
- "Profile missing" means any of: no `## Glue` in context and not exactly one `profile-*` skill listed; two profiles listed; no `board:` key.
- `core/hooks/pull-core.sh` and `core/commands/update-harness.md` update `harness-core@harness`, `harness-work@harness` and `harness-personal@harness`; each fails silently when not installed.
- `scripts/check-names.sh` (new): `bash scripts/check-names.sh` exits 1 and prints each hit (`file:line: text`) when `core/` contains `74ef3f29`, `FSVjt7tWMt8kusiq46Kv7y`, `41c69e9e` or `yousuf-mj/`; else prints `check-names: ok` and exits 0. Hits listed in `scripts/check-names.allow` (one `path` per line) are ignored. Spec 012 adds the word check.

## Error and edge cases
- Board tool fails and `missed-updates` is set: park in Notion as today (0a). Notion fails: `glue-pending/` file as today.
- Board tool fails and `missed-updates: none`: one line `Glue not updated: <error>` (wording #15), plus the `inbox.md` line.
- `inbox.md` missing: create it with the line. Folder not reachable: say `Glue folder not reachable` (wording #16) in one line and write nothing.
- `repos:` empty with a board set: every repo event is guarded (asks, or inbox line unattended).

## Acceptance criteria
- AC-07.1 Both profiles have a `## Glue` section with exactly the keys and values in Contracts, and no `type:`, `path:` or `## Core version`.
- AC-07.2 `bash scripts/check-names.sh` passes on main after this slice: no board slug, board link, Notion id or `yousuf-mj/` in `core/`.
- AC-07.3 `add-to-quest` section 0 reads the board, board link and `missed-updates` from `## Glue`; with `board: none` it calls no board or Notion tool and appends the `inbox.md` line in the format in Behaviour.
- AC-07.4 With the profile missing, `add-to-quest` asks the question in Behaviour when a person is present, and writes nothing and reports `Glue not updated: no profile` when unattended.
- AC-07.5 The repo guard behaves as in Behaviour, in `add-to-quest`.
- AC-07.6 `sign-off`'s "Park ideas" rule and `add-to-quest`'s no-match slip go through the same board rule (board `dumps` or `inbox.md`).
- AC-07.7 `orchestrate-build`'s builder prompt includes the active `## Glue` block, and says a builder without it counts as profile missing.
- AC-07.8 `pull-core.sh` and `update-harness.md` include `harness-personal@harness`.
- AC-07.9 Versions: `harness-core` 0.1.14, `harness-personal` 0.1.1, `harness-work` 0.1.6.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Script | `check-names.sh` | T1 |
| Hand check (skill prose) | profile reading, guard, unattended | T2–T5 |

- T1 → AC-07.2: run `bash scripts/check-names.sh` on the branch (passes); add `74ef3f29` to a scratch file in `core/` (fails with that line); remove it.
- T2 → AC-07.3: in a Claude Code session with the work profile, ask `add-to-quest` to record "Note: test" for epic `test`. Expect no board or Notion call in the transcript and the inbox line in `~/glue/inbox.md`.
- T3 → AC-07.4: builder-style run with no profile in the prompt. Expect `Glue not updated: no profile` and no tool writes.
- T4 → AC-07.5: personal profile, "PR opened" for `yousuf-mj/other-repo`. Expect the guard question.
- T5 → AC-07.1, AC-07.8, AC-07.9: `git grep -n "## Glue" profiles/` shows both; `git grep -n "harness-personal@harness" core/` shows both files; plugin.json versions match.

## Files likely to change
- `profiles/personal/skills/profile-personal/SKILL.md`, `profiles/personal/.claude-plugin/plugin.json`
- `profiles/work/skills/profile-work/SKILL.md`, `profiles/work/.claude-plugin/plugin.json`
- `core/skills/add-to-quest/SKILL.md`, `core/skills/sign-off/SKILL.md`, `core/skills/orchestrate-build/SKILL.md`
- `core/hooks/pull-core.sh`, `core/commands/update-harness.md`, `core/.claude-plugin/plugin.json`
- `scripts/check-names.sh`, `scripts/check-names.allow` (new)
- `README.md` (Profiles section: the `## Glue` format), `CHANGELOG.md`

## Non-functional
- Release order: the two profile plugins merge and publish before `harness-core` 0.1.14 (design 7 step 1).

## Decisions
- `## Glue` format and the profile-missing rule: from the approved design (by you)
- Inbox line wording `(from add-to-quest)`: stays `add-to-quest` until spec 012 renames it (agent recommendation, not yet confirmed)

## Your actions
- [ ] Choose wording rows 11–16
- [ ] Approve this spec (blocks build)
