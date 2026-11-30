Glue quest: glue-008-owl-without-board
# 008 · Owl without a board

Status: draft
Route: feature
Design: docs/designs/glue-revamp-plan/design.md (3.3 "Rules under board: none")
Depends on: 007
Ships in: harness-core 0.1.14 (old names)

## Summary
- Owl reads the board, repos and Notion source from the profile; nothing about them is written into Owl any more.
- At work (`board: none`), Owl still sets a focus, checks time and runs the sweep, keeping its records as files in `~/glue/owl/`.
- Owl's hand-off checklist at work only checks things that exist there: docs, the repo and branches.
- Status: waiting for your sign-off.

## Scope
Owl's "Where things live", Focus, Hand-off, Sweep and records follow the board rule from spec 007. Under `board: none` they use the folder.

## Out of scope
- Renaming `quest`/`saga`/`dumps`/`forge` in Owl (spec 012)
- New Owl features; the calendar rules are unchanged

## Behaviour
- **Personal.** Given the personal profile, when Owl runs a focus, then it reads the board from `## Glue`, the repo from `repos:`, and behaves exactly as today.
- **Work focus.** Given `board: none`, when Owl runs a focus, then it gathers from `<folder>/inbox.md`, today's and yesterday's `<folder>/journal/YYYY-MM-DD.md`, the latest `<folder>/owl/focus-*.md`, `<folder>/owl/sweep-latest.md`, each repo in `repos:`, and the calendar; it makes no board or Notion call.
- **Work focus record.** When the focus is set, then Owl writes `<folder>/owl/focus-YYYY-MM-DD-N.md` (N = 1 + the highest N for that date).
- **Previous focus.** Given the latest focus file has `status: active`, then Owl asks done, parked or switched, as today, and updates that file's `status`, `outcome` and `checkedAt`.
- **Empty repos.** Given `repos:` is empty, then Owl skips repo checks and says `No repos set in the profile` (wording #17) once per focus.
- **Park.** A parked idea goes through `add-to-quest` (spec 007): `inbox.md` at work.
- **Hand-off at work.** The checklist keeps only: doc saved with a `**Status:**` line; spec on main with its status; design landed in `docs/designs/current/`; no leftover `docs/spec-*` branch; next skill named. Rows needing the board (epic with a stage step, one ticket per spec, Glue fields, ideas as backlog tickets) are skipped without a ❌.
- **Sweep at work.** Owl's sweep lists `inbox.md` lines and project docs idle 14+ days and writes `<folder>/owl/sweep-latest.md`.

## Contracts
Focus file, YAML front matter only (same fields as the board document):

```
---
date: 2026-12-02
focus: <text>
questId: null
sagaId: null
budget: 45
startedAt: 2026-12-02T09:10:00Z
checkedAt: 2026-12-02T09:10:00Z
status: active        # active | done | parked | switched
outcome: null
by: yousuf
nextMeeting: null     # or {start, end, subject}
meetingChoice: null   # wrap | park | null
---
```

`sweep-latest.md`: front matter `at`, `stale: [{kind, id, title, idleDays}]`, `decided: [{id, choice, at}]`. Under `board: none`, `kind` is `inbox` or `doc`, and `id` is the inbox line's date and text, or the doc path.

## Error and edge cases
- `<folder>/owl/` missing: create it on the first write.
- Folder not reachable: say `Glue folder not reachable` (wording #16) in one line, run the focus without records, and don't ask about a previous focus.
- Two focus files with the same date and N: use the later `startedAt`.

## Acceptance criteria
- AC-08.1 `owl/SKILL.md` names no board slug, board link or repo; it reads `board`, `repos` and `missed-updates` from `## Glue`. `scripts/check-names.sh` passes.
- AC-08.2 Under `board: none`, the focus gathers exactly the sources in Behaviour and makes no board or Notion call.
- AC-08.3 Focus records are written as `<folder>/owl/focus-YYYY-MM-DD-N.md` with the front matter in Contracts; the latest is chosen by date then N.
- AC-08.4 Empty `repos:` gives `No repos set in the profile` once and no repo calls.
- AC-08.5 The work hand-off checklist has only the rows in Behaviour and shows no ❌ for skipped board rows.
- AC-08.6 The sweep under `board: none` writes `<folder>/owl/sweep-latest.md` with `kind` `inbox` or `doc`.
- AC-08.7 With the personal profile, focus, hand-off and sweep behave as before this slice.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Script | no board or repo names | T1 |
| Hand check (skill prose) | work focus, records, checklist, sweep | T2–T5 |

- T1 → AC-08.1: `bash scripts/check-names.sh` passes.
- T2 → AC-08.2, AC-08.3, AC-08.4: work profile, empty `repos:`, run "owl focus". Expect no board call, `No repos set in the profile`, and a new `focus-…-1.md`.
- T3 → AC-08.3: run focus again the same day with the first still active. Expect the done/parked/switched question and `focus-…-2.md`.
- T4 → AC-08.5: work profile, run Owl's hand-off for write-spec. Expect only the work rows.
- T5 → AC-08.6, AC-08.7: run "owl sweep" with the work profile, then the personal one. Expect the file at work and today's board behaviour at home.

## Files likely to change
- `core/skills/owl/SKILL.md`, `CHANGELOG.md`

## Decisions
- Owl at work keeps focus and sweep records as files in `~/glue/owl/` (by you)
- Front matter only, no body: keeps one format for app and Claude Code (agent recommendation, not yet confirmed)

## Your actions
- [ ] Choose wording row 17
- [ ] Approve this spec (blocks build)
