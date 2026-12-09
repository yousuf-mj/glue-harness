# 021 · build-from-spec uses a repo's verify skill, at the laptop

Status: draft
Route: feature
Estimate: 4 h agent time, approval to merged PR (estimate)
Depends on: 019, 020
Ships in: glue-core 0.4.2
Design: [docs/designs/make-verify.md](../../docs/designs/make-verify.md) (section 3.5); wording: [docs/designs/make-verify-wording.md](../../docs/designs/make-verify-wording.md)

## Summary
- After this slice, a build in a repo that has a verify skill proves its change the same way every time: launch, doctor, walk every acceptance scenario, a short regression pass, clean up.
- A repo with no matching verify skill builds as it does today, plus one note suggesting `make-verify`.
- Two builds on one machine can't start the same app at once: one waits for the other, or stops with `BLOCKED`.
- Evidence stays on the laptop; the PR carries the redacted summary table.
- Status: Waiting for your sign-off.

## Scope
Changes to build-from-spec's "Verify for real" step and its PR Evidence line, one rule in orchestrate-build's builder prompt, a `--match` mode in `check-verify-skill.py`, a lock script, and fixture specs with tests that prove it.

## Out of scope
- Evidence commits, REST PR actions and squash merging (022). PR opening stays as build-from-spec does it today.
- Other skills using the verify skill (design-sync's Build check stays as it is).
- An upkeep skill; `make-verify refresh` is the only repair path.

## Behaviour
**Scenario 1: find the skill.** When Verify for real starts (after merging main), Then build-from-spec collects the changed files, `git diff --name-only <default branch>...HEAD` (the default branch is `git symbolic-ref --short refs/remotes/origin/HEAD`, else `origin/main`), together with the spec's "Files likely to change" links resolved to repo-relative paths. It drops every path under `specs/`, `docs/` or `.agents/` and every `*.md` file. It runs `python3 "<base directory of build-from-spec>/../make-verify/scripts/check-verify-skill.py" --match <files…>` from the repo root, where the base directory is the one the harness reports when the skill loads. Every printed skill is used; a frontend-plus-API change can use two.

**Scenario 2: none found, or the finder fails.**
- Exit 3 (no verify skills in the repo): today's Verify for real steps, and `No verify skill: run make-verify` (#11) in the PR's `Noticed, not touching` list.
- Exit 1 (skills exist, none cover these files): the same, with `No verify skill covers these files: run make-verify refresh` (#12).
- Any other exit code, or the script not found (an older glue-core): today's steps, no Noticed line, and one line in Review notes saying why.
- It never blocks. These two Noticed lines stay in the PR's list but are not counted in the Glue Note's `<n> items` (build-from-spec §Tell Glue).

**Scenario 3: lock.** Given a found skill with `Parallel runs: no`, Then before launching it takes the lock with the lock script (C2): `verify-lock.sh take <app> <branch> --wait 60`, repeated, one call per round, until it exits 0 or the total wait reaches `verify-lock.sh limit` seconds. On timeout it stops with `BLOCKED: another build held the verify lock` (#15) and never carries on without the lock. It runs `verify-lock.sh touch <app>` at launch, after the Doctor, after each feature and at the start of cleanup, and `verify-lock.sh release <app> <branch>` when cleanup finishes, including after a failure. With `Parallel runs: yes`, there is no lock.

**Scenario 4: walk and regress.** Given a found skill, Then it launches, runs the Doctor, walks every UI or service AC scenario with the drive recipe (UI at 1280×800 and 390×844), and also drives, as a regression pass, every feature whose `<feature-id>` appears as a whole word in the spec's Behaviour or Acceptance criteria sections, plus the first feature listed in `features/README.md` as a smoke check. Then it runs Cleanup.

**Scenario 5: failure.** The Doctor fails or a step fails: relaunch and retry once. If it still fails, sort the cause:
- **Unexplained observable change:** the failing step's expected result is something the spec's own diff changes and the spec's text doesn't mention. Stop and propose the spec change, or return `BLOCKED` (#29) when unattended. Never edit the recipe.
- **Recipe out of date:** a handle or command changed, and the spec's text explains it (a renamed button, a moved route). Fix only the selector or command. The recipe diff goes in Review notes. Removing a step is a cheap-green change: stop as above.
- **App broken by this change:** any other failing check. Fix the code.
- **Fails on main too:** a regression-pass feature the spec doesn't touch fails. Run that feature in a temporary worktree of the default branch, under the same lock, after running the verify skill's Cloud setup lines there (for example `npm install`); remove the worktree afterwards. If it fails there too, do not fix it: add `Fails on main: <feature>` (#14) to the Noticed list and carry on. If the instance can't start on main, the result is unknown: treat the failure as this build's own and write `could not check main` in Review notes.
- **Environment missing:** do today's steps for what can't run, and write `Verify not run: <reason>` (#16) or `blocked: seed lacks <x>` (#17) in Evidence.
- **Unexplained drift:** the Doctor fails twice for a reason the spec doesn't explain (such as a new dev command): today's steps plus `Verify skill out of date: run make-verify refresh` (#13) in the Noticed list.

**Scenario 6: map upkeep.** Given the spec adds a user journey, Then the same PR adds its feature file under `features/` and lists it in `features/README.md`, proven by that step's drive. Given the spec changes a journey, Then the feature file is updated under the recipe rule in scenario 5.

**Scenario 7: evidence in the PR.** Before copying anything into the PR, it runs `redact-evidence.py --skill-dir <skill folder> .verify-evidence`. The Evidence line of the PR body then holds the `summary.md` table as text and one line: `Screenshots are in .verify-evidence/ on the laptop and are not committed.` Screenshots are not redacted; they never leave the laptop. Nothing from `.verify-evidence/` is committed.

## Contracts
**C1 `check-verify-skill.py --match <file>…`** (adds to 019 C6; run from the repo root; uses `fnmatch.fnmatchcase`). Reads `Covers:` from every `.claude/skills/verify-*/SKILL.md` and prints, one per line and sorted, the skill's name without the `verify-` prefix for each skill where any given repo-relative file matches any glob. Exit 0 if at least one name was printed; 1 if verify skills exist and none matched; 3 if `.claude/skills/` is missing or holds no `verify-*` folder; 2 if it can't be read (`check-verify-skill: cannot read .claude/skills`) or no files were given (`check-verify-skill: no files given`). It does no other checks.

**C2 `core/skills/build-from-spec/scripts/verify-lock.sh`** (bash, executable). The lock is the directory `$(git rev-parse --git-common-dir)/verify-<app>.lock`, shared by all worktrees. Subcommands:
- `limit`: prints 600, or the whole number in the file `$(git rev-parse --git-common-dir)/verify-lock-wait` if it exists. Exit 0.
- `take <app> <branch> [--wait N]` (N from 0 to 60, default 0): tries `mkdir`; on success writes `.owner.tmp` (one line, `<UTC time as YYYY-MM-DDTHH:MM:SSZ> <branch>`) and `mv`s it to `owner`, prints `taken`, exit 0. If the lock is held it polls every 5 seconds for up to N seconds; if still held it prints `held by <branch> since <time>` and exits 4. A held lock is stale when `owner` has not been modified for 30 minutes, or `owner` is missing and the lock directory is over 60 seconds old; a missing `owner` under 60 seconds old counts as held. A stale lock is broken by `mv`-ing the directory to `verify-<app>.lock.stale-<epoch>` (if that `mv` fails, another builder won: treat as held), then `mkdir` is tried once more.
- `touch <app>`: updates `owner`'s modification time. Exit 0 (also when the lock is missing, printing `no lock`).
- `release <app> <branch>`: removes the lock directory only if `owner`'s branch equals `<branch>`; otherwise prints `not held by this branch` and leaves it. Exit 0 either way.
- Any other arguments: prints `verify-lock: usage: limit | take <app> <branch> [--wait N] | touch <app> | release <app> <branch>` and exits 2.

**C3 build-from-spec `SKILL.md`, §3.** Replace the two bullets "If the slice has a UI…" and "If it's a service…" with:
- `If the repo has a verify skill, follow references/verify-skill.md for the UI or service check: it finds the skill, takes the lock, walks every AC, runs a short regression pass, and sorts failures.`
- `Without one, add the Noticed line it names, then: for a UI slice, open it in a browser at laptop and phone widths, walk every Given/When/Then scenario or acceptance criterion, check the console for errors, and capture screenshots of both as evidence. These walk screenshots are the PR evidence. Don't add screenshot steps to the automated suite for that. For a service, run it locally and exercise the happy path and the spec's error cases.`

**C4 build-from-spec `SKILL.md`, §5 and Tell Glue.** In §5 Evidence, append: `With a verify skill: the redacted summary.md table, and the line Screenshots are in .verify-evidence/ on the laptop and are not committed.` In Tell Glue, append to the Note rule: `Noticed lines that start with "No verify skill" are not counted.`

**C5 `core/skills/build-from-spec/references/verify-skill.md`:** holds scenarios 1 to 7 above as steps, with the exact commands and the texts #11 to #16 and #29. `SKILL.md` stays under 90 lines.

**C6 orchestrate-build builder prompt:** add one sentence: `Verify for real uses the repo's verify skill when one covers the change (build-from-spec §3). If the verify lock times out, or the recipe needs a cheap-green change, return BLOCKED with the reason.`

**C7 fixtures.** A committed fixture verify skill at `tests/fixtures/sample-web/.claude/skills/verify-sample-web/` (`Covers: server.js, package.json`, `Parallel runs: no (single data dir)`, passes the checker). Fixture specs in `tests/fixtures/sample-web/specs/`, each `Status: approved`, `Route: feature`, with ACs and a "Files likely to change" list in paths relative to the sample app:
- `901-add-greeting.md`: when signed in, `/` shows `Hello, demo` (a new journey `greeting`).
- `902-rename-button.md`: renames the "Add to basket" button to "Add to cart", and says so in Scope.
- `903-change-total.md`: changes the sample app so the basket count starts at 1, which the spec doesn't mention.

## Error and edge cases
| Case | Result |
|---|---|
| `--match` with no files | Prints `check-verify-skill: no files given`, exits 2; build-from-spec does today's steps (scenario 2) |
| A changed file matches two skills | Both are used, locks taken in alphabetical order |
| Lock `owner` missing | Held if the lock directory is under 60 seconds old, stale after |
| Two waiters both see a stale lock | One `mv` succeeds and takes the lock; the other treats it as held |
| A second builder in another worktree of the same repo | Shares the lock (same git common dir) |
| The verify skill's launch command differs from what the spec's change implies | Unexplained drift: scenario 5 |
| Cleanup fails | Report it in Evidence; still release the lock |
| Redaction exits 1 before the PR text is written | Stop before writing the Evidence line; name the file and line |

## Acceptance criteria
- AC-21.1 `check-verify-skill.py --match` behaves as C1: sorted names without the `verify-` prefix, exit codes 0, 1, 2 and 3, and the two exit-2 messages.
- AC-21.2 With a matching skill, build-from-spec launches, runs the Doctor, walks every AC scenario at both widths, drives the named features plus the smoke feature, then cleans up.
- AC-21.3 With no verify skills the Noticed list holds #11; with skills that don't match, #12; with any other `--match` result or a missing script, no Noticed line and one Review-notes line. None of these blocks, and none counts toward the Glue Note.
- AC-21.4 `verify-lock.sh` behaves as C2: `take` is atomic, an old or ownerless lock is broken, a young ownerless lock counts as held, two concurrent takes on a stale lock give exactly one `taken`, `touch` refreshes the lock, `release` by another branch changes nothing, and `limit` honours the `verify-lock-wait` file.
- AC-21.5 A held lock makes the builder wait in rounds of up to 60 seconds and, on timeout, stop with #15. With `Parallel runs: yes` there is no lock.
- AC-21.6 A recipe change limited to a handle or command that the spec's text explains is made and appears in Review notes; an observable result the spec doesn't mention changing, or a removed step, stops (or returns `BLOCKED` #29 unattended) and edits nothing.
- AC-21.7 A regression feature that fails on the default branch too is not fixed and adds #14; one that can't start on the default branch is treated as this build's own failure and noted `could not check main`.
- AC-21.8 Environment-missing and drift cases write #16, #17 or #13 as scenario 5 says.
- AC-21.9 A spec that adds a journey adds its feature file and index entry in the same PR.
- AC-21.10 The PR Evidence line holds the redacted summary table and the not-committed line, and `.verify-evidence/` is never committed.
- AC-21.11 `core/skills/build-from-spec/SKILL.md` is under 90 lines, has the C3 and C4 text, and `references/verify-skill.md` and `scripts/verify-lock.sh` exist; orchestrate-build has the C6 sentence; the three repo checks pass.
- AC-21.12 The `--match` input drops paths under `specs/`, `docs/` and `.agents/` and every `*.md` file, and the script path is built from the skill's base directory, so it runs from a repo that is not glue-harness.
- AC-21.13 Every message a person reads is the chosen text of wording rows #11 to #17 and #29.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Unit (script) | `--match`, lock script | new cases in `scripts/test_check-verify-skill.sh`; new `scripts/test_verify-lock.sh` |
| Repo checks | Line count, text, checks | new `scripts/test_build-verify.sh` |
| Skill dry runs | build-from-spec on the sample app | agent dry runs (T4) |

- T1 → AC-21.1, AC-21.12: add `--match` cases: one matching skill; two matching; none matching with a skill present (exit 1); `.claude/skills/` missing (exit 3); a folder with no `verify-*` (exit 3); unreadable folder (exit 2); no files (exit 2); a workspace-dependency glob matching; case-sensitive matching.
- T2 → AC-21.4, AC-21.5: `test_verify-lock.sh` in a throwaway git repo: take, held (exit 4, message), stale by an old `owner` (`touch -t`), ownerless young and old, two background `take`s racing on a stale lock (exactly one `taken`), `touch`, `release` by the wrong and right branch, `limit` with and without the file, and the usage error.
- T3 → AC-21.11: `test_build-verify.sh` checks `wc -l` of build-from-spec is under 90, the C3, C4 and C6 text is present, the reference file and lock script exist and are executable, and runs the three repo checks.
- T4 → AC-21.2, AC-21.3, AC-21.6 to AC-21.10, AC-21.13: dry runs on a throwaway copy of `tests/fixtures/sample-web/` (with its committed fixture skill), a local bare repo as `origin`, no profile. One fresh subagent each, building from:
  - `901-add-greeting.md`: every AC walked at both widths, a new `greeting` feature file and index line, a redacted summary table in the PR Evidence, nothing committed from `.verify-evidence/`.
  - `902-rename-button.md`: the recipe's selector updated and its diff in Review notes.
  - `903-change-total.md`: a stop or `BLOCKED` (#29) and no edit to any recipe.
  - a copy with `.claude/skills/` removed: #11; a copy whose skill `Covers:` another folder: #12; a copy with an older glue-core path (script not found): no Noticed line and a Review-notes line.
  - a feature seeded to fail on the default branch outside the spec: #14 and no fix.
  - a lock held by a scripted holder (`verify-lock.sh take` run before the build, and the `verify-lock-wait` file set to 5): the builder waits in rounds, then stops with #15. With the holder released after 3 seconds: the builder waits, then runs.

## Files likely to change
`core/skills/build-from-spec/SKILL.md`; new `core/skills/build-from-spec/references/verify-skill.md`; new `core/skills/build-from-spec/scripts/verify-lock.sh`; `core/skills/orchestrate-build/SKILL.md`; `core/skills/make-verify/scripts/check-verify-skill.py`; `tests/fixtures/sample-web/specs/` and `tests/fixtures/sample-web/.claude/skills/verify-sample-web/` (new); `scripts/test_check-verify-skill.sh`; new `scripts/test_verify-lock.sh`; new `scripts/test_build-verify.sh`; `CHANGELOG.md`; `core/.claude-plugin/plugin.json`; `specs/make-verify/README.md`.

## Non-functional requirements
- No single shell call in the lock procedure runs longer than 60 seconds.
- Dry runs touch no real repo and no Glue board.

## Decisions
- build-from-spec's verify detail goes in a reference file so SKILL.md stays under 90 lines (you, 2026-12-09).
- The lock has no PID: it goes stale by timestamp (30 minutes untouched) and is broken by an atomic `mv` (you, 2026-12-09).
- The regression pass covers named features plus one smoke feature, not the whole map (round 3 finding, accepted by you).
- A lock timeout returns `BLOCKED` and never carries on (round 3 finding, accepted by you).
- The two "No verify skill" Noticed lines don't count toward the Glue Note (decided for you).
- Wording rows #11 to #17 and #29 chosen by tier rules (decided for you).

## Your actions
- [ ] Approve the spec, or say what to change (blocks build)
