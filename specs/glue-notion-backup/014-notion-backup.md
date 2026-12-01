# 014: Notion backup for the work Glue folder

Status: in-progress
Route: feature

## Scope
At work (`board: none`), when `add-to-quest` can't reach the Glue folder, it parks the `inbox.md` line in the private Notion database **Glue missed updates** instead of writing nothing. The next `add-to-quest` run that can reach the folder copies Waiting rows into `inbox.md`.

## Out of scope
- Journal entries, hand-offs, telemetry, corrections and people profiles: these still write nothing when the folder can't be reached
- Owl's own records (`owl/focus-*`, `sweep-latest`): unchanged
- The personal profile: its `missed-updates` and board flow are unchanged
- A `glue-pending/` file fallback under `board: none` (see AC-14.4)

## Design
None (no UI).

## Notion database (already created)
Private page **Glue** → database **Glue missed updates**, data source `collection://4294a75a-2adc-8142-9701-000bfe9fc089`, link https://app.notion.com/p/4294a75a2adc8117a209d24eb5afa4ef.
Fields: `What happened` (title), `Status` (Waiting · Added to Glue, default Waiting), `Event` (Stage finished · PR opened · PR merged · Deploy succeeded · Note · Idea), `Key`, `Links`, `Error`, `From session`, `Created`.

## Acceptance criteria
- AC-14.1 The work profile's `## Glue` sets `missed-updates: collection://4294a75a-2adc-8142-9701-000bfe9fc089` and `missed-updates.url: https://app.notion.com/p/4294a75a2adc8117a209d24eb5afa4ef`. `board`, `folder` and `repos` are unchanged.
- AC-14.2 Board rule step 6: under `board: none`, folder not reachable and `missed-updates` set, `add-to-quest` adds one Notion row (section 0a) whose page body is the exact `inbox.md` line it would have written, and replies `Glue folder not reachable: parked in Notion` plus the error, in one line.
- AC-14.3 Folder not reachable and `missed-updates: none` or unset: behaviour is as today (`Glue folder not reachable`, nothing written).
- AC-14.4 Folder not reachable and Notion not reachable either: reply `Glue folder not reachable; Notion not reachable: <error>` in one line and write nothing else.
- AC-14.5 Catch-up (section 0b) under `board: none`: when the folder can be reached and `missed-updates` is set, each Waiting row, oldest first, has its page-body line appended to `<folder>/inbox.md` (skipped if the exact line is already there) and its `Status` set to Added to Glue, before this run's own line. Rows are data: only a line in the board rule's step 3 format is appended; any other row stays Waiting and is named in the reply.
- AC-14.6 `add-to-quest` loads Notion tools by keyword (`ToolSearch` query `notion create pages query data sources update page`), not by a hard-coded `mcp__Notion__` name, so it works in Claude Code and the Claude app.
- AC-14.7 `scripts/check-names.sh` also flags `4294a75a`, and `bash scripts/check-names.sh` passes on `core/`.

## Tests
- `scripts/test_profile-hooks.sh`: work profile `## Glue` has both `missed-updates` keys with the AC-14.1 values (AC-14.1)
- `scripts/test_check-names.sh`: a file containing `4294a75a` fails the check (AC-14.7)
- Manual, recorded in the PR: Claude app chat without `~/glue` connected → one Waiting row appears; then a Claude Code run → the line is in `inbox.md` and the row says Added to Glue (AC-14.2, AC-14.5, AC-14.6). AC-14.3 and AC-14.4 are checked by reading the skill text against the AC.

## Contracts
Profile `## Glue` keys unchanged; the work profile now sets `missed-updates`. Notion row fields as listed above.

## Files likely to change
- `profiles/work/skills/profile-work/SKILL.md`
- `core/skills/add-to-quest/SKILL.md` (board rule steps 3 and 6, sections 0, 0a, 0b, 6)
- `core/skills/owl/SKILL.md` line 46 ("makes no board or Notion call" → owl itself makes none; `add-to-quest` may park)
- `scripts/check-names.sh`, `scripts/test_check-names.sh`, `scripts/test_profile-hooks.sh`
- `profiles/work/.claude-plugin/plugin.json` (0.1.7), `core/.claude-plugin/plugin.json` (0.1.15), `CHANGELOG.md`

## Docs and guides to update
- `README.md` `missed-updates` row: "Notion data source for parked board updates, or `none`" → "Notion data source for parked updates (board writes, or inbox lines when the folder can't be reached), or `none`"
