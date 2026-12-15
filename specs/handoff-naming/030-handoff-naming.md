# 030: one naming rule for every Glue hand-off

Status: done
Approved: 2026-12-14 (owner)
Route: feature
Estimate: 45 minutes of agent time from approval to merged PR (estimate)
Measured: 5 min, first to last build commit · 8 ACs · real run no · PR #98
Depends on: 028 (glue status)
Ships in: glue-core, next patch release (version set at release)

## Scope
Every Glue hand-off is titled `<product> - <theme> - handoff`, has the same six sections, and every skill that writes one ends its reply with the same closing line. A new chat that opens with that title picks up the matching hand-off, and `glue_status.py` prints each hand-off's title and can pick one by title.

## Decisions (owner, 14 Dec 2026)
- Product is the thing being built (the app, dashboard or skill); theme is the piece of work. Example: `Engineering health - dashboard redesign - handoff`.
- Owl's hand-off ends with the closing line only when the stage's run wrote a hand-off file; otherwise it keeps its 👉 next step.
- The standing-rules template gains the 20-turn hand-off rule with the new closing line, so new Glue folders get it.
- Title match is exact after normalising both sides: leading `#` and spaces removed, a trailing bracketed date removed (`(14 Dec)`, `[2026-12-14]`), lower-cased, spaces collapsed.
- `glue_status.py` moves to `# glue-scripts-version: 0.4.0` (new flag); `me` carries the same string.

## Out of scope
- The private `~/glue/standing-rules.md` (outside this repo: edit by hand)
- Renaming existing hand-off files or their headings
- Reading hand-offs from Notion, the board or a claude.ai Project in `glue_status.py`
- Any other change to owl, sign-off, add-to-glue or me
- Bumping `core/.claude-plugin/plugin.json`

## Design
None (no UI). Output format under Contracts.

## Acceptance criteria
- AC-30.1 `add-to-glue` section 6 "Writing one": line 1 is `# <product> - <theme> - handoff`, with the example `# Engineering health - dashboard redesign - handoff` and what product and theme mean; line 2 `Delete when: …`; line 3 `Lead mode: on` when set; `**Type this to start the next chat:**` with the same words as the heading. The rule names both `handover-*.md` and the Glue folder's `handoff/YYYY-MM-DD-HHMM.md`. The old `<what the next chat does> - <project> handover` rule is gone.
- AC-30.2 `add-to-glue` section 6 lists the six hand-off sections (Focus, Done, Open loops (max 3, rest counted), Decisions (who decided), Links, Next step) and the exact closing line `🧠 Hand-off saved to <path>. Start a fresh chat with: <product> - <theme> - handoff`. `sign-off` section 7 and `owl` section 5 (only when a hand-off file was written) end with that same line.
- AC-30.3 `me` "Glue state in one call": a new chat whose first message ends in `- handoff` counts as "pick up handoff"; the run adds `--match '<that message>'`; with no match it reads the newest and says so in one line.
- AC-30.4 `glue_status.py` prints `Title: <first line without leading #>` under `## Hand-off:` (`Title: none` for an empty file).
- AC-30.5 `--match "<text>"` picks the newest hand-off whose title matches by the normalising rule, even when a newer one exists.
- AC-30.6 `--match` with no matching title prints the newest hand-off plus the line `No hand-off titled "<text>": showing the newest`. Exit code stays 0.
- AC-30.7 Line 2 of `glue_status.py` and the string in `me` are both `# glue-scripts-version: 0.4.0`.
- AC-30.8 `core/templates/glue-files/standing-rules.md` has the 20-turn hand-off rule ending with the AC-30.2 closing line.

## Tests
`scripts/test_glue-status.sh` (fixture `tests/fixtures/glue-status/`, temp copies for new files):
- T1, T8 updated to `0.4.0` (AC-30.7)
- T5 updated: the section includes `Title: Hand-off 10 December 12:30` (AC-30.4)
- T10 `--match "hand-off 9 december 17:00 (9 Dec)"` picks `2026-12-09-1700.md` (AC-30.5)
- T11 `--match "nothing like this"` prints the newest and the no-match line, exit 0 (AC-30.6)
- T12 grep checks: add-to-glue heading rule and six sections, closing line in add-to-glue, sign-off, owl and the template, `- handoff` in me (AC-30.1, 30.2, 30.3, 30.8)

## Contracts
`glue_status.py <folder> [--today YYYY-MM-DD] [--match "<text>"]`. Hand-off section:
```
## Hand-off: handoff/<name>.md
Title: <first line>
No hand-off titled "<text>": showing the newest   (only when --match found nothing)
Next step: <text>
```

## Files likely to change
`core/skills/add-to-glue/SKILL.md`, `core/skills/sign-off/SKILL.md`, `core/skills/owl/SKILL.md`, `core/skills/me/SKILL.md`, `core/hooks/glue_status.py`, `scripts/test_glue-status.sh`, `core/templates/glue-files/standing-rules.md`, `CHANGELOG.md`, `specs/handoff-naming/`

## Docs and guides to update
`CHANGELOG.md`: an `## Unreleased` line naming spec 030.
