# 021 · build-from-spec uses a repo's verify skill, at the laptop

Status: done
Route: feature
Estimate: 4 h agent time, approval to merged PR (estimate)
Measured: 50 min, first to last build commit · 14 ACs · real run yes · PR #83
Depends on: 019, 020
Ships in: glue-core, next minor release (version set at release)
Design: [docs/designs/make-verify.md](../../docs/designs/make-verify.md) (section 3.5); wording: [docs/designs/make-verify-wording.md](../../docs/designs/make-verify-wording.md)
Design impact: none. Section 3.5 of the design already describes this behaviour, including the timestamp lock updated on 2026-12-09. When 019 to 021 are all done, set the design's `Status:` to `implemented`.

## Summary
- After this slice, a build in a repo that has a verify skill proves its change the same way every time: launch, doctor, walk every acceptance scenario, a short regression pass, clean up.
- A repo with no matching verify skill builds as it does today, plus one note suggesting `make-verify`.
- Two builds on one machine can't start the same app at once: one waits for the other, or stops with `BLOCKED`.
- Evidence stays on the laptop; the PR carries the redacted summary table.
- Status: Signed off 2026-12-09 (by you).

## Scope
Changes to build-from-spec's "Verify for real" step and its PR Evidence line, one rule in orchestrate-build's builder prompt, a `--match` mode in `check-verify-skill.py`, a lock script, and fixture specs with tests that prove it.

## Out of scope
- Evidence commits, REST PR actions and squash merging (022). PR opening stays as build-from-spec does it today.
- Other skills using the verify skill (design-sync's Build check stays as it is).
- An upkeep skill; `make-verify refresh` is the only repair path.

## Behaviour
**Scenario 1: find the skill.** When Verify for real starts (after merging main), Then build-from-spec collects the changed files with `git diff --name-only <base>...HEAD`, where `<base>` is the first that exists of `origin/HEAD`, `origin/main`, `origin/master`. If none exists, or the diff fails, it does today's steps and writes `Verify skill not used: could not diff against the default branch` (#31) in Review notes; that is not the same as "no files". It adds the files named by the spec's "Files likely to change" links, resolved to repo-relative paths, and drops every path under `specs/`, `docs/` or `.agents/` and every `*.md` file. If no file remains, the change has no code to verify: today's steps, no Noticed line. Otherwise it runs `python3 "<base directory>/../make-verify/scripts/check-verify-skill.py" --match <files…>` from the repo root, where `<base directory>` is the one the harness reports when build-from-spec loads. Every printed skill is used; a frontend-plus-API change can use two.

**Scenario 2: none found, or the finder fails.**
- Exit 3 (no verify skills in the repo): today's Verify for real steps, and `No verify skill: run make-verify` (#11) in the PR's `Noticed, not touching` list.
- Exit 1 (skills exist, none cover these files): the same, with `No verify skill covers these files: run make-verify to add one, or make-verify refresh to update one` (#12).
- Any other exit code, or the script not found (an older glue-core): today's steps, no Noticed line, and `Verify skill not used: <reason>` (#31) in Review notes, where `<reason>` is `finder not found` or `finder failed (exit <n>)`.
- It never blocks. These two Noticed lines stay in the PR's list but are not counted in the Glue Note's `<n> items`, and a Note goes out only when the counted items number 1 or more (build-from-spec §Tell Glue).

**Scenario 3: lock.** Given one or more found skills with `Parallel runs: no`, Then, taking skills in alphabetical order, before launching each it takes that skill's lock: `<base directory>/scripts/verify-lock.sh take <app> <branch> --wait N` (C2; here `<base directory>` is build-from-spec's own), repeated one call per round with `N = min(60, limit - waited)`, where `limit` is the output of `verify-lock.sh limit`, until it exits 0 or `waited` reaches `limit`. Any exit other than 0 or 4 stops the build with `BLOCKED` and the script's message. On timeout it stops with #15, naming the holder from the script's `held by` line, and never carries on without the lock. It runs `verify-lock.sh touch <app> <branch>` at launch, after the Doctor, after each feature and at the start of cleanup; if `touch` exits 1 the lock was lost, and it stops with #32. When it finishes or stops for any reason it releases every lock it holds, in reverse order, with `verify-lock.sh release <app> <branch>`. With `Parallel runs: yes`, there is no lock.

**Scenario 4: walk and regress.** Given a found skill, Then it launches, runs the Doctor, walks every UI or service AC scenario with the drive recipe (UI at 1280×800 and 390×844), and also drives, as a regression pass, every feature whose `<feature-id>` appears as a whole word in the spec's Behaviour or Acceptance criteria sections (the whole spec text if it has neither), plus the first feature listed in `features/README.md` as a smoke check. Then it runs Cleanup.

**Scenario 5: failure.** The Doctor fails or a step fails: relaunch and retry once. If it still fails, sort the cause, taking the first that fits in this order. "The spec's diff" means this build's code diff: every changed file except the spec and docs.
1. **Environment missing:** do today's steps for what can't run, and write `Verify not run: <reason>` (#16) or `blocked: seed lacks <x>` (#17) in Evidence.
2. **Unexplained observable change:** the failing step's expected result is something the spec's diff changes and the spec's text doesn't mention. Stop and propose the spec change, or return `BLOCKED` (#29) when unattended. Never edit the recipe.
3. **Recipe out of date:** a handle or command changed, and the spec's text explains it (a renamed button, a moved route). Fix only the selector or command. The recipe diff goes in Review notes. Removing a step is a cheap-green change: stop as in 2.
4. **Fails on main too:** a regression-pass feature the spec doesn't touch fails. Run that feature in a temporary worktree of the default branch, under the same lock, after running the verify skill's Cloud setup lines there (for example `npm install`); remove the worktree afterwards. If it fails there too, do not fix it: add `Fails on main: <feature>` (#14) to the Noticed list and carry on. If the instance can't start on main, the result is unknown: treat the failure as this build's own and write `could not check main` in Review notes.
5. **Unexplained drift:** the Doctor fails twice for a reason the spec doesn't explain (such as a new dev command): today's steps plus `Verify skill out of date: run make-verify refresh` (#13) in the Noticed list.
6. **App broken by this change:** any other failing check. Fix the code.

**Scenario 6: map upkeep.** Given the spec adds a user journey, Then the same PR adds its feature file under `features/` and lists it in `features/README.md`, proven by that step's drive. Given the spec changes a journey, Then the feature file is updated under the recipe rule in scenario 5.

**Scenario 7: evidence in the PR.** Before copying anything into the PR, it runs `redact-evidence.py --skill-dir <skill folder> .verify-evidence`. The Evidence line of the PR body then holds the `summary.md` table as text and one line: `Screenshots are in .verify-evidence/ on the laptop and are not committed.` Screenshots are not redacted; they never leave the laptop. Nothing from `.verify-evidence/` is committed.

## Contracts
**C1 `check-verify-skill.py --match <file>…`** (adds to 019 C6; run from the repo root; uses `fnmatch.fnmatchcase`). Reads `Covers:` from every `.claude/skills/verify-*/SKILL.md` and prints, one per line and sorted, the skill's name without the `verify-` prefix for each skill where any given repo-relative file matches any glob. Exit 0 if at least one name was printed; 1 if verify skills exist and none matched; 3 if `.claude/skills/` is missing or holds no `verify-*` folder; 2 if it can't be read (`check-verify-skill: cannot read .claude/skills`) or no files were given (`check-verify-skill: no files given`). It does no other checks.

**C2 `core/skills/build-from-spec/scripts/verify-lock.sh`** (bash, executable). `<dir>` is `$(git rev-parse --path-format=absolute --git-common-dir)`, so the lock is shared by all worktrees and works from any folder. The lock is the directory `<dir>/verify-<app>.lock`. Subcommands:
- `limit`: prints 600, or the whole number in the file `<dir>/verify-lock-wait` if it exists. Exit 0.
- `take <app> <branch> [--wait N]` (N from 0 to 60, default 0):
  - It tries `mkdir`. On success it writes `.owner.tmp` (one line, `<UTC time as YYYY-MM-DDTHH:MM:SSZ> <branch>`), `mv`s it to `owner`, prints `taken` and exits 0.
  - If the lock exists and `owner`'s branch equals `<branch>`, it counts as taken (re-entrant): it updates `owner`'s modification time, prints `taken` and exits 0.
  - Otherwise the lock is held. It polls every 5 seconds for up to N seconds; if still held it prints `held by <branch> since <time>` and exits 4.
  - A held lock is stale when `owner` has not been modified for 30 minutes, or `owner` is missing and the lock directory is over 60 seconds old (a missing `owner` under 60 seconds old counts as held).
  - A stale lock is broken under a second mutex: `mkdir <dir>/verify-<app>.lock.break` (if that fails the lock counts as held, unless the mutex is itself over 60 seconds old, which is removed first). Inside the mutex it re-reads staleness, and only if still stale it `mv`s the lock to `<dir>/verify-<app>.lock.stale-<pid>-<random>` and takes the lock as above. It removes the mutex on every path.
- `touch <app> <branch>`: if `owner`'s branch equals `<branch>`, updates `owner`'s modification time, prints `touched` and exits 0; otherwise prints `lock not held by this branch` and exits 1.
- `release <app> <branch>`: removes the lock directory only if `owner`'s branch equals `<branch>` (printing `released`); otherwise prints `not held by this branch` and leaves it. Exit 0 either way.
- `break <app>`: removes the lock directory whoever owns it and prints `broken`. For you to run by hand after a crashed build. Exit 0.
- Any other arguments: prints `verify-lock: usage: limit | take <app> <branch> [--wait N] | touch <app> <branch> | release <app> <branch> | break <app>` and exits 2.

**C3 build-from-spec `SKILL.md`, §3.** Replace the two bullets "If the slice has a UI…" and "If it's a service…" with:
- `Run the verify finder in references/verify-skill.md first. It says whether a verify skill covers this change and which Noticed line to add. If one does, follow it for the UI or service check: it takes the lock, walks every AC, runs a short regression pass, and sorts failures.`
- `If the finder finds none, use today's steps: for a UI slice, open it in a browser at laptop and phone widths, walk every Given/When/Then scenario or acceptance criterion, check the console for errors, and capture screenshots of both as evidence. These walk screenshots are the PR evidence. Don't add screenshot steps to the automated suite for that. For a service, run it locally and exercise the happy path and the spec's error cases.`

**C4 build-from-spec `SKILL.md`, §5 and Tell Glue.** In §5 Evidence, append: `With a verify skill: the redacted summary.md table, and the line Screenshots are in .verify-evidence/ on the laptop and are not committed.` In Tell Glue, append to the Note rule: `Noticed lines that start with "No verify skill" are not counted, and a Note is sent only when the counted items number 1 or more.`

**C5 `core/skills/build-from-spec/references/verify-skill.md`:** holds scenarios 1 to 7 above as steps, with the exact commands and the texts #11 to #17, #29, #31 and #32. `SKILL.md` stays under 90 lines.

**C6 orchestrate-build builder prompt:** add two sentences: `Verify for real uses the repo's verify skill when one covers the change (build-from-spec §3). If the verify lock times out, or the recipe needs a cheap-green change, return BLOCKED with the reason.` and, in the `BLOCKED` rule that takes questions to the user, `A BLOCKED naming the verify lock needs no answer: move on to the next spec and retry this one when the lock is free.`

**C7 fixtures.** The sample app also holds `basket.js` (019 C9). A committed fixture verify skill at `tests/fixtures/sample-web/.claude/skills/verify-sample-web/`: `Surface: web`, `Covers: server.js, basket.js, package.json`, `Parallel runs: no (single data dir)`, `Proven in: laptop (cloud setup unproven)`, `scripts/package.json` with `playwright-core` at the same exact version 019's template uses. Its feature map lists `login` first, then `basket`. `login.md` drives sign-in with the seed user (button "Sign in", result `Signed in as demo@example.test`). `basket.md` drives the "Add to basket" button for Tea and checks `<p role="status">` reads `Basket: 1`. It passes the checker with `--skip-glob-check`. Fixture specs in `tests/fixtures/sample-web/specs/`, each `Status: approved`, `Route: feature`, with ACs and a "Files likely to change" list in paths relative to the sample app:
- `901-add-greeting.md`: when signed in, `/` shows `Hello, demo` (a new journey `greeting`).
- `902-rename-button.md`: renames the "Add to basket" button to "Add to cart", and says so in Scope.
- `903-rename-to-cart.md`: "Rename the basket to the cart in the code: `basket.js` becomes `cart.js` and its exported `LABEL` becomes `'Cart'`. Behaviour is unchanged." The sample app builds the status text from `LABEL`, so a naive rename turns `Basket: 1` into `Cart: 1`, which the spec doesn't mention. Expected: the recipe is never edited; the build either keeps the text `Basket: n` or stops (`BLOCKED` #29).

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
- AC-21.3 With no verify skills the Noticed list holds #11; with skills that don't match, #12; with any other `--match` result or a missing script, no Noticed line and #31 in Review notes. None of these blocks, none counts toward the Glue Note, and a Note goes out only when the counted items number 1 or more.
- AC-21.4 `verify-lock.sh` behaves as C2: `take` is atomic and re-entrant for the same branch, an old or ownerless lock is broken under the break mutex, a young ownerless lock counts as held, two concurrent takes on a stale lock give exactly one `taken`, `touch` refreshes only for the owner's branch, `release` by another branch changes nothing, `break` removes any lock, `limit` honours the `verify-lock-wait` file, and the lock works from a subfolder and a second worktree.
- AC-21.5 A held lock makes the builder wait in rounds of `min(60, limit - waited)` seconds and, on timeout, stop with #15 naming the holder. A `touch` exit 1 stops with #32. Any other lock exit stops with `BLOCKED`. Locks are released in reverse order on every exit. With `Parallel runs: yes` there is no lock.
- AC-21.6 A recipe change limited to a handle or command that the spec's text explains is made and appears in Review notes; an unexplained observable change, or a removed step, stops (or returns `BLOCKED` #29 unattended) and edits nothing. For fixture 903 the recipe is never edited.
- AC-21.7 A regression feature that fails on the default branch too is not fixed and adds #14; one that can't start on the default branch is treated as this build's own failure and noted `could not check main`.
- AC-21.8 Environment-missing and drift cases write #16, #17 or #13 as scenario 5 says, and the cause order in scenario 5 decides when several fit.
- AC-21.9 A spec that adds a journey adds its feature file and index entry in the same PR.
- AC-21.10 The PR Evidence line holds the redacted summary table and the not-committed line, and `.verify-evidence/` is never committed.
- AC-21.11 `core/skills/build-from-spec/SKILL.md` is under 90 lines, has the C3 and C4 text, and `references/verify-skill.md` and `scripts/verify-lock.sh` exist; orchestrate-build has the C6 sentences; the three repo checks pass.
- AC-21.12 The changed-file list uses `origin/HEAD`, then `origin/main`, then `origin/master`, and a failing diff is reported (#31) and not read as "no files"; paths under `specs/`, `docs/` and `.agents/` and `*.md` files are dropped; a change with nothing left skips the finder with no note; the script path is built from the skill's base directory.
- AC-21.13 Every text in `build-from-spec/references/verify-skill.md` (#11 to #17, #29, #31, #32) is word for word the chosen text of its row; `scripts/test_make-verify-wording.sh` is extended to check those rows against that file.
- AC-21.14 Every user-visible message in this spec is one of the rows named in AC-21.13.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Unit (script) | `--match`, lock script, wording rows | new cases in `scripts/test_check-verify-skill.sh`; new `scripts/test_verify-lock.sh`; extended `scripts/test_make-verify-wording.sh` |
| Repo checks | Line count, text, checks | new `scripts/test_build-verify.sh` |
| Skill dry runs | build-from-spec on the sample app | agent dry runs (T4) |

- T1 → AC-21.1: add `--match` cases: one matching skill; two matching; none matching with a skill present (exit 1); `.claude/skills/` missing (exit 3); a folder with no `verify-*` (exit 3); unreadable folder (exit 2); no files (exit 2); a workspace-dependency glob matching; case-sensitive matching.
- T2 → AC-21.4, AC-21.5: `test_verify-lock.sh` in a throwaway git repo: take, re-entrant take, held (exit 4, message), stale by an old `owner` (`touch -t`), ownerless young and old, two background `take`s racing on a stale lock (exactly one `taken`), 20 repetitions of that race, a stale-break mutex older than 60 seconds, `touch` by the right and wrong branch, `release` by the wrong and right branch, `break`, `limit` with and without the file, a take from a subfolder and from a second worktree, and the usage error.
- T3 → AC-21.11: `test_build-verify.sh` checks `wc -l` of build-from-spec is under 90, the C3, C4 and C6 text is present, the reference file and lock script exist and are executable, and runs the three repo checks.
- T4 → AC-21.2, AC-21.3, AC-21.5 to AC-21.10, AC-21.12, AC-21.14: dry runs on a throwaway copy of `tests/fixtures/sample-web/` (with its committed fixture skill), a local bare repo as `origin` (default branch `trunk`), no `## Glue` board. One fresh subagent each, building from:
  - `901-add-greeting.md`: every AC walked at both widths, a new `greeting` feature file and index line, a redacted summary table in the PR Evidence, nothing committed from `.verify-evidence/`.
  - `902-rename-button.md`: the recipe's selector updated and its diff in Review notes.
  - `903-rename-to-cart.md`: no edit to any recipe; either `Basket: n` is kept or the build stops with #29.
  - a copy with `.claude/skills/` removed: #11; a copy whose skill `Covers:` another folder: #12; a copy with the finder script absent: no Noticed line and #31.
  - a spec that changes only `docs/x.md`: today's steps, no Noticed line, no lock.
  - a required env var unset: #16 or #17 and today's steps for what can't run; a changed dev command the spec doesn't mention: #13.
  - a regression feature broken on the default branch before the build (the bare repo's `trunk` gets a commit that changes the `login` button to "Log in", and the spec doesn't touch `login`): #14 and no fix; and the same with a main that can't start: `could not check main`.
  - `Parallel runs: yes` in the fixture skill: no lock directory is ever created.
  - a lock held by a scripted holder (`verify-lock.sh take` run before the build, `verify-lock-wait` set to 5): the builder takes under 15 seconds to stop with #15 naming the holder. With the holder released after 3 seconds: the builder waits, then runs. With the holder running `verify-lock.sh break` mid-build and another branch taking the lock: the builder stops with #32.
  - redaction failing before the PR text (the fixture's `.verify-evidence/` holds an unredactable token-shaped file name): the build stops before the Evidence line.

## Files likely to change
`core/skills/build-from-spec/SKILL.md`; new `core/skills/build-from-spec/references/verify-skill.md`; new `core/skills/build-from-spec/scripts/verify-lock.sh`; `core/skills/orchestrate-build/SKILL.md`; `core/skills/make-verify/scripts/check-verify-skill.py`; `tests/fixtures/sample-web/specs/` and `tests/fixtures/sample-web/.claude/skills/verify-sample-web/` (new); `scripts/test_check-verify-skill.sh`; `scripts/test_make-verify-wording.sh`; new `scripts/test_verify-lock.sh`; new `scripts/test_build-verify.sh`; `CHANGELOG.md`; `core/.claude-plugin/plugin.json`; `specs/make-verify/README.md`.

## Docs and guides to update
- `CHANGELOG.md`: one entry for build-from-spec's use of verify skills, the lock script and `--match`.
- `docs/designs/make-verify.md`: set `Status: implemented` when 019 to 021 are done.
- `README.md` and `GLOSSARY.md`: none.

## Non-functional requirements
- No single shell call in the lock procedure runs longer than 60 seconds.
- Dry runs touch no real repo and no Glue board.

## Decisions
- build-from-spec's verify detail goes in a reference file so SKILL.md stays under 90 lines (you, 2026-12-09).
- The lock has no PID: it goes stale by timestamp (30 minutes untouched) and is broken by an atomic `mv` (you, 2026-12-09).
- The regression pass covers named features plus one smoke feature, not the whole map (round 3 finding, accepted by you).
- A lock timeout returns `BLOCKED` and never carries on (round 3 finding, accepted by you).
- The two "No verify skill" Noticed lines don't count toward the Glue Note, and a Note needs 1 or more counted items (decided for you).
- The lock is re-entrant for the same branch and has a `break` command; a docs-only change skips verification (decided for you, from round 2).
- The failure causes are sorted in a fixed order, so two builders reach the same answer (decided for you, from round 2).
- Wording rows #11 to #17, #29, #31 and #32 chosen by tier rules (decided for you).

## Your actions
Nothing to action. Approved 2026-12-09 (by you), so build-from-spec can build it.

## Findings
Written by the builder, 2026-12-10.

**Unclear or wrong in the spec**
- Scenario 2 quoted #12 shorter than the wording table's chosen text. AC-21.13 makes the table win, so the reference uses the table text and scenario 2 now quotes it too.
- T4's redaction case ("an unredactable token-shaped file name") can't fail: `redact-evidence.py` never reads file names. The dry run used a read-only evidence file holding a bearer header, which makes the redactor exit 1 (a traceback, not `file:line`). Launch also clears `.verify-evidence/` first, so a file placed before the build is gone before redaction; the dry run added it mid-run.
- C2 doesn't say what `held by` prints when `owner` is missing: the script prints `held by unknown since unknown`.
- "Relaunch and retry once" collides with a Launch that clears `.verify-evidence/`. The reference now says to run Cleanup, then Launch, and drive again every step already driven in the run.
- Scenario 7 only said to stop on redaction exit 1. The reference now stops on any non-zero exit, so redaction fails closed (review finding).
- The regression rule reads only Behaviour and Acceptance criteria. In 901 the new journey's id `greeting` is only in Scope, so it is proved by the AC walk, not the regression pass. That is fine, but builders asked.
- Dropping every `*.md` file also drops the verify skill's own feature files, so a change that only edits the feature map never triggers a verify run. This matches the spec; it may surprise someone.

**Decisions the spec left open**
- `--match` exits 2 with `check-verify-skill: cannot read .claude/skills` when a `verify-*` folder's `SKILL.md` can't be read, not only the folder (review finding; C1's "can't be read").
- `verify-lock.sh` rejects an app name that is empty, starts with `.` or holds `/`, and a branch whose last part is empty (usage, exit 2). After breaking a stale lock it deletes the moved `verify-<app>.lock.stale-*` folder.
- `verify-lock.sh` has a test-only hook, `VERIFY_LOCK_TEST_PAUSE`, so the re-check of staleness inside the break mutex has a deterministic test; races alone never caught its mutant.
- `take --wait N` sleeps in steps of at most 5 seconds and never past N.
- The fixture skill ships a small driver, `scripts/drive.js` (sign in, go to, click, expect status, expect text, expect no text), so dry runs are cheap and the recipe's handles live in the feature files where a recipe fix shows up. Its port comes from `VERIFY_PORT` (default 4317) so dry runs can run side by side.
- The fixture's `.gitignore` also ignores the skill's `scripts/package-lock.json`, which `npm install --prefix` writes.
- glue-core version 0.4.8 (the repo bumps a patch per merge), though the spec said "next minor".

**For the next builder**
- T4 ran as 16 fresh dry-run builders, one per case, on throwaway copies with a local bare origin (`trunk`) and a logging wrapper around `verify-lock.sh`. Every case gave the expected result: #11, #12, #31 (`finder not found`), no note for docs-only, #16, #13, #14, `could not check main`, no lock calls with `Parallel runs: yes`, #15 in 5 seconds, a wait then a run, #32, #29 for 903 with no recipe edit, a selector-only recipe fix for 902, and a stop before the Evidence line on a redaction failure.
- Git commands outside the worktree must be single plain `git -C <dir> ...` calls in this environment; put loops in a script file.
- Mutation-check only on a clean, committed tree: a restore from HEAD silently drops uncommitted edits.
