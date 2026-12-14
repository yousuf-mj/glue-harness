# 023: open-pr skill names the branch and opens the PR

Glue ticket: glue-023-open-pr
Status: done
Approved: 2026-12-09 (owner, in chat)
Route: feature
Estimate: 45 minutes of agent time from approval to merged PR (estimate)
Measured: 4 min, first to last build commit · 9 ACs · real run no · PR #69

## Scope
A new core skill, `open-pr`, that turns "open a PR" into a well-named branch and an open pull request to main: `<prefix>/<summary>`, pushed, with the PR open and its link in the reply. Builder branches move to the same prefixes.

## Why
Cloud sessions start on a random branch such as `claude/zen-cannon-y5zxr1`, which says nothing about the work. On 9 Dec 2026 the owner asked for names like `feat/ui-design-standards`, and for the agent to open the PR so the owner only has to merge it.

## Decisions (owner, 9 Dec 2026)
- Prefixes: the repo's existing set, `feat/`, `fix/`, `hotfix/`, `docs/`, `chore/`
- Name: `open-pr`
- The request is the yes: push and open without asking again; never a draft; the owner always merges
- Summary: 2 to 5 kebab-case words, starting with the spec number when the work comes from a spec
- Builder branches: `build/<NN>-<slug>` becomes `feat/<NN>-<slug>` (or `fix/` for a fix spec); `docs/spec-<NN>-ready` stays as it is

## Out of scope
- Merging, approving or closing PRs
- Deleting old branches, on GitHub or locally
- Watching the PR after it opens (CI, review comments)
- Commit message prefixes (Conventional Commits)
- Renaming branches that already have an open PR

## Design
None (no UI).

## Acceptance criteria
- AC-23.1 `core/skills/open-pr/SKILL.md` exists with `name: open-pr` and a description that triggers on "open a PR", "make a PR", "raise a PR" and "create a branch". `python3 scripts/check-frontmatter.py` passes.
- AC-23.2 Branch name: `<prefix>/<summary>`. The prefix is one of `feat/` (new or changed behaviour, skills included), `fix/` (a bug fix), `hotfix/` (an urgent fix to something broken on main), `docs/` (docs and specs only) or `chore/` (versions, scripts, upkeep), and the skill defines each in one line. The summary is 2 to 5 lowercase kebab-case words taken from the request, at most 50 characters in all, and starts with the 3-digit spec number when the work comes from a spec (`feat/022-glue-on-notion`, otherwise `feat/ui-design-standards`).
- AC-23.3 Renaming: when the current branch doesn't match AC-23.2 (for example `claude/zen-cannon-y5zxr1` or `main`), the skill creates the named branch at the current commit and pushes it. It never pushes to main. The old branch is left in place and named in the reply. A branch that already matches is kept.
- AC-23.4 Uncommitted changes: the skill lists them and asks whether to commit them into this PR. It pushes nothing until answered.
- AC-23.5 The PR opens to main without a second question, not as a draft, and is never merged by the skill. Title: `Spec <NN>: <title>` when from a spec, otherwise a one-line summary. Body: the repo's PR template headings if it has one; otherwise `Summary`, `Checks` (what ran and the result, failures included) and `Open for you`. It carries `glue:<id>` when the work has a Glue ticket, and the session's attribution lines.
- AC-23.6 The reply gives the branch, the PR link and one action: merge it when you're happy. When the branch already has an open PR, the skill pushes to it and replies with that link instead of opening a second.
- AC-23.7 If the push is refused, the skill retries once, then replies `Push refused: <error>` and opens no PR.
- AC-23.8 After the PR opens, the skill runs `add-to-glue` with a **PR opened** event.
- AC-23.9 `orchestrate-build` names builder branches `feat/<NN>-<slug>`, or `fix/<NN>-<slug>` for a fix spec, and its push check names `feat/*` and `fix/*`. `build-from-spec` names its branch by `open-pr`'s rule. No `build/` branch name remains under `core/`. `docs/spec-<NN>-ready` is unchanged.

## Tests
- `scripts/test_open-pr.sh`: the skill names all five prefixes with their meanings, both example names and the 50-character limit (AC-23.2); says it never pushes to main and never merges (AC-23.3, AC-23.5); and `grep -rn "build/" core/` finds no branch name (AC-23.9)
- `python3 scripts/check-frontmatter.py` (AC-23.1)
- Real run: the build's own PR is opened with `open-pr` from this session's `claude/...` branch, which proves AC-23.3, AC-23.5 and AC-23.6. AC-23.4 and AC-23.7 are checked by reading the skill (no test can refuse a push here).

## Contracts
None.

## Files likely to change
- `core/skills/open-pr/SKILL.md` (new)
- `core/skills/orchestrate-build/SKILL.md`, `core/skills/build-from-spec/SKILL.md`
- `scripts/test_open-pr.sh` (new)
- `core/.claude-plugin/plugin.json` (next patch version), `CHANGELOG.md`

## Docs and guides to update
- `docs/skill-status.md`: add the row `| open-pr | 2 | done | New: names the branch <prefix>/<summary> and opens the PR (spec 023) |`
- `README.md`: add `open-pr` wherever the core skills are listed, or "None" if they aren't listed
