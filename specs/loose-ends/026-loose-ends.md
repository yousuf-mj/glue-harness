# 026: loose ends from specs 019 and 020

Status: done
Approved: 2026-12-10 (owner, in advance, lunch run)
Route: feature
Estimate: 1.5 h of agent time from approval to merged PR (estimate)
Measured: 4 min, first to last build commit · 7 ACs · real run no · PR #81
Depends on: none
Ships in: glue-core, next patch release (version set at release)

## Scope
Five small fixes found while building 019 and 020: a make-verify Doctor that can't skip the port-owner check, a quiet pre-commit hook, README wording for make-verify, five wording gaps in make-verify's steps, and a rule that `writing` loads for every draft, Notion included.

## Why
- PR #71 (019) Noticed list: the Doctor can skip "port owned by this run", and the hooks "print their output twice per commit".
- PR #77 (020) Noticed list: README still says "web UI app", and dry-run agents hit five gaps in make-verify's steps.
- Learning 2026-12-10 (writing): a restructure summary was drafted straight into Notion without loading `writing`.

## Out of scope
- Any change to `core/skills/make-verify/scripts/check-verify-skill.py`. Spec 021 is changing it now. A checker rule that the Doctor calls `port-owner.sh` is a later spec.
- Any file in 021's "Files likely to change" list except `CHANGELOG.md`.
- New wording rows in `references/wording.md`.
- Bumping `core/.claude-plugin/plugin.json`.

## Design
None (no UI).

## Acceptance criteria
- AC-26.1 New `core/skills/make-verify/scripts/port-owner.sh <port> <pid-file>` (bash, executable). It reads the listening pids for the TCP port with `lsof -nP -iTCP:<port> -sTCP:LISTEN -t`, or `ss -ltnpH "sport = :<port>"` when `lsof` is missing. Results:
  - The pid in the file is one of them: prints `port-owner: ok`, exit 0.
  - Something else listens: prints `port-owner: port <port> is held by pid <pids>, not <pid>`, exit 1.
  - Nothing listens: prints `port-owner: nothing listens on port <port>`, exit 1.
  - Wrong arguments, a port that isn't a whole number, or a missing or empty pid file: prints `port-owner: usage: port-owner.sh <port> <pid-file>`, exit 2.
  - Neither tool exists: prints `port-owner: needs lsof or ss`, exit 2.
- AC-26.2 `core/skills/make-verify/SKILL.md` makes every generated skill use it:
  - Line 14 adds `port-owner.sh` (bash, with `lsof` or `ss`) to the list of scripts.
  - Step 6's copy line copies `scripts/port-owner.sh` (executable) for every surface.
  - Helpers lists it for every surface.
  - The Doctor text is replaced as in AC-26.5.
  - Step 8 adds, before the checker line: ``Before the checker, confirm the Doctor calls `scripts/port-owner.sh`; if it doesn't, add the call.``
- AC-26.3 `.githooks/pre-commit` prints nothing when all three checks pass. When one fails, it prints that check's problem lines once, then `pre-commit: fix the lines above, then commit again.` Exit codes are unchanged.
- AC-26.4 `README.md`'s make-verify bullet reads: ``- `make-verify` writes a repo's own verify skill for a web UI app, an HTTP service or API, or both (laptop path).`` Its test list adds `test_save-exchange.sh` and `test_port-owner.sh`.
- AC-26.5 `core/skills/make-verify/SKILL.md` closes the five dry-run gaps. Each quoted line below is the exact raw text, backticks included:
  1. **Try-start.** New first bullet of step 5:
     > Try-start: run step 4's run command once from the repo root with `nohup` in the background, output to `.verify-scratch/try-start.log` and its pid to `.verify-scratch/pid`. Wait up to 60 seconds for the ready signal (the page heading or a health route answers), then stop that pid and read the log for the cases below.
  2. **No database.** In Launch, `a free port and its own database name each run` becomes:
     > a free port each run and, only if the app uses a database, its own database name
  3. **Sign-in.** In the Doctor, `one read-only check: process up, expected port owned by this run,` becomes:
     > one check that changes no app data (signing in or getting a token may create a session; nothing else is written): process up, `.claude/skills/verify-[app]/scripts/port-owner.sh [port] .verify-scratch/pid` exits 0 (exit 1 fails the Doctor),
  4. **Branch first.** Step 6 starts with:
     > First create branch `chore/verify-[app]` (or `chore/verify-[app]-refresh`) from the current branch, or switch to it if a declined run left it, so nothing is written on the starting branch.

     Step 9's ``Create branch `chore/verify-[app]` (or `-refresh`).`` becomes `Stay on the branch from step 6.`
  5. **Fresh shell.** `Each shell is fresh, so every Drive block sets its own variables.` becomes:
     > Each shell call is fresh: only files on disk carry over, not variables, `cd`, functions or exports. Every block starts at the repo root and reads what it needs from files (the pid from `.verify-scratch/pid`, the port from `.verify-evidence/port`, both written by Launch). A process outlives its shell only when started with `nohup` and its pid saved.
- AC-26.6 `core/skills/writing/SKILL.md` §0 gains: `Load this skill for every draft people will read, wherever it is written: chat, a file, Claude Docs, Notion, Google Docs, Confluence, Slack or email. Text written straight into a docs tool is still a draft.` Its description ends `Use for drafting, editing or reviewing prose, including text written straight into Notion, Claude Docs or another docs tool.`
- AC-26.7 `CHANGELOG.md` has an `## Unreleased` heading at the end, if there isn't one yet, with one line for spec 026. `core/.claude-plugin/plugin.json` is unchanged. `python3 scripts/check-frontmatter.py`, `bash scripts/check-names.sh` and `python3 scripts/check-shared.py` pass.

## Tests
- New `scripts/test_port-owner.sh` (AC-26.1). Start `python3 -m http.server` on a free port and write its pid to a file, then check:
  - That pid gives exit 0.
  - A pid file holding `$$` gives exit 1 with the "held by" text.
  - A free port gives exit 1 with "nothing listens".
  - No arguments, `abc` as the port, and a missing pid file each give exit 2.
- Extend the hook part of `scripts/test_check-frontmatter.sh` (AC-26.3):
  - A good commit's combined output holds no line starting `check-`.
  - A bad commit prints its problem line exactly once and ends with the `pre-commit:` line.
- New `scripts/test_loose-ends.sh` (AC-26.2, AC-26.4 to AC-26.7):
  - `grep -F` finds each exact text in its named file.
  - Each replaced text is gone: `one read-only check`, `own database name each run.`, `Each shell is fresh, so every Drive block`, step 9's line starting `- Create branch`, `for a web UI app (laptop path)`.
  - `git diff origin/main -- core/.claude-plugin/plugin.json` is empty.
  - The three repo checks pass.

## Contracts
`port-owner.sh` as in AC-26.1. Nothing else changes.

## Files likely to change
- `core/skills/make-verify/SKILL.md`
- `core/skills/make-verify/scripts/port-owner.sh` (new)
- `.githooks/pre-commit`
- `README.md`
- `core/skills/writing/SKILL.md`
- `scripts/test_port-owner.sh` (new), `scripts/test_loose-ends.sh` (new), `scripts/test_check-frontmatter.sh`
- `CHANGELOG.md`
- `specs/loose-ends/README.md`

## Docs and guides to update
- `README.md`: the make-verify bullet, as in AC-26.4.
- `CHANGELOG.md`: under `## Unreleased`: `- Spec 026: make-verify Doctors check the port owner with the new port-owner.sh, five step-wording gaps closed, pre-commit is quiet on success, writing loads for every draft (Notion included)`.

## Decisions (Claude, 10 Dec 2026, pre-approved by owner)
- **Port check goes in a helper, not the checker.** Spec 021 changes `check-verify-skill.py` now, so this spec doesn't touch it. A shipped helper the Doctor calls is a real check, and step 8 confirms the call is there.
- **Exact pid match only.** Step 6 already says Launch starts the server itself, so a forked child holding the port is the bug this check exists to catch.
- **`lsof` first, then `ss`.** macOS has `lsof` and not `ss`; cloud Linux images often have `ss` and not `lsof`.
- **Hooks: no double run, so make them quiet.** In a clone and a worktree, passing and failing, each commit ran the hook once. The second copy came from builders running the three checks by hand straight after `git commit` in the same command (019 build log, release commit). A hook that prints nothing on success stops that. `check-names` already did.
- **The branch is created at step 6, not step 9.** Branch before any write is a standing rule. Step 5's try-start writes only to `.verify-scratch/`, and nothing is staged before step 6 adds it to `.gitignore`.
- **Sign-in counts as allowed in the Doctor.** Every Doctor signs in, so "read-only" was never true. "Changes no app data" is the real rule.
- **The `writing` rule stays out of `me` for now.** Spec 028 changes `me` in parallel; a one-line pointer in `me` is a follow-up once 028 merges.
- **Safe to build alongside 021.** The only file both specs change is `CHANGELOG.md`, and a line under `## Unreleased` merges cleanly.
- **The route is feature, not quick.** It adds a script that every generated verify skill ships.

## Findings
Builder notes, 10 Dec 2026 (branch `feat/026-loose-ends`).

### Unclear or wrong in the spec
- AC-26.1 doesn't say where messages go. Results print to stdout; the usage and "needs lsof or ss" messages print to stderr, like `save-exchange.sh`. A Doctor that captures only stdout sees nothing on exit 2.
- AC-26.1 doesn't say how several "held by" pids are joined. They print sorted and unique, joined by `, ` (an IPv4 and an IPv6 listener from one process count once).
- The Tests list leaves out the empty pid file that AC-26.1 names. I added that case, plus a pid file that isn't a number and a pid file holding a prefix of the owning pid (see Decisions below).
- AC-26.4 adds `test_port-owner.sh` to README's test list but not `test_loose-ends.sh`, so I left that one out.

### Decisions the spec left open
- A pid file whose content isn't a whole number exits 2 with the usage line. Without this, a pattern such as `.*` would match any pid.
- If `ss` shows a listener but no pid (the process belongs to another user), the message says `held by pid unknown`, exit 1.
- The hook sends a failing check's lines to stderr, merging the check's stdout and stderr, so each line prints once.

### Surprises in the code
- Without root, `lsof` does not list another user's sockets, so a port held by another user's process reads as `nothing listens`. Exit 1 either way, so the Doctor still fails, but the message is wrong. An old `ss` without `-H` errors out and reads the same way.
- `test_save-exchange.sh` (the Latin-1 header case) and `test_core-rename.sh` (the failed-move case) each fail once on the base branch too. Both are in the PR's Noticed list.

### Notes for the next builder
- The `ss` branch was tested only with a fake `ss` on PATH: this cloud image has `lsof` and no `ss`.
- Follow-ups the spec names: a checker rule that the Doctor calls `port-owner.sh` (after 021), and a one-line `writing` pointer in `me` (after 028).
