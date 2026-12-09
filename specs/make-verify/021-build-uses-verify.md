# 021 · build-from-spec uses a repo's verify skill, at the laptop

Status: draft
Route: feature
Estimate: 3 h agent time, approval to merged PR (estimate)
Depends on: 019, 020
Ships in: glue-core 0.4.2
Design: [docs/designs/make-verify.md](../../docs/designs/make-verify.md) (section 3.5); wording: [docs/designs/make-verify-wording.md](../../docs/designs/make-verify-wording.md)

## Summary
- After this slice, a build in a repo that has a verify skill proves its change the same way every time: launch, doctor, walk every acceptance scenario, a short regression pass, clean up.
- A repo with no matching verify skill builds as it does today, plus one note suggesting `make-verify`.
- Two builds on one machine can't start the same app at once: one waits for the other, or stops with `BLOCKED`.
- Evidence stays on the laptop; the PR carries the summary table.
- Status: Waiting for your sign-off.

## Scope
Changes to build-from-spec's "Verify for real" step and its PR Evidence line, one rule in orchestrate-build's builder prompt, a `--match` mode in `check-verify-skill.py`, and fixture specs with dry runs that prove it.

## Out of scope
- Evidence commits, REST PR actions and squash merging (022). PR opening stays as build-from-spec does it today.
- Other skills using the verify skill (design-sync's Build check stays as it is).
- An upkeep skill; `make-verify refresh` is the only repair path.

## Behaviour
**Scenario 1: find the skill.** When Verify for real starts (after merging main), Then build-from-spec collects the changed files, `git diff --name-only origin/main...HEAD`, together with the spec's "Files likely to change" links resolved to repo-relative paths, and runs `python3 ../make-verify/scripts/check-verify-skill.py --match <files…>` (path relative to build-from-spec's own skill folder, from the repo root). Every printed skill is used; a frontend-plus-API change can use two.

**Scenario 2: none found.** Given `--match` exits 3 (no verify skills in the repo), Then build-from-spec does today's Verify for real steps and adds `No verify skill: run make-verify` (wording #11) to the PR's `Noticed, not touching` list. Given exit 1 (skills exist, none cover these files), Then the same, with `No verify skill covers these files: run make-verify refresh` (#12). It never blocks.

**Scenario 3: lock.** Given a found skill with `Parallel runs: no`, Then before launching, it takes the lock: `mkdir "$(git rev-parse --git-common-dir)/verify-<app>.lock"` and writes `owner` inside it (contract C2). If `mkdir` fails, it reads `owner`: when the PID is not running (`kill -0`) or the lock is over 2 hours old, it removes the lock and takes it. Otherwise it waits in rounds of 60 seconds, one shell call per round, up to the wait limit (C3). On timeout it stops with `BLOCKED: another build held the verify lock` (#15) and never carries on without the lock. It removes the lock when cleanup finishes, including after a failure. With `Parallel runs: yes`, there is no lock.

**Scenario 4: walk and regress.** Given a found skill, Then it launches, runs the Doctor, walks every UI or service AC scenario with the drive recipe (UI at 1280×800 and 390×844), and also drives, as a regression pass, every feature whose `<feature-id>` appears in the spec's text, plus the first feature listed in `features/README.md` as a smoke check. Then it runs Cleanup.

**Scenario 5: failure.** The Doctor fails or a step fails: relaunch and retry once. If it still fails, sort the cause:
- **App broken by this change:** a failing check. Fix the code.
- **Recipe out of date:** the fix may change only handles or commands (a selector, a route), and only when the spec's own change explains it. Changing an observable result, or removing a step, is a cheap-green change: stop and propose it; an unattended builder returns `BLOCKED`. The recipe diff goes in Review notes.
- **Fails on main too:** a regression-pass feature the spec doesn't touch fails: run that feature on a clean checkout of `origin/main` (a temporary worktree, removed afterwards). If it fails there too, do not fix it. Add `Fails on main: <feature>` (#14) to the Noticed list and carry on.
- **Environment missing:** do today's steps for what can't run, and write `Verify not run: <reason>` (#16) or `blocked: seed lacks <x>` (#17) in Evidence.
- **Unexplained drift:** the Doctor fails twice for a reason the spec doesn't explain (such as a new dev command): today's steps plus `Verify skill out of date: run make-verify refresh` (#13) in the Noticed list.

**Scenario 6: map upkeep.** Given the spec adds a user journey, Then the same PR adds its feature file under `features/` and lists it in `features/README.md`, proven by that step's drive. Given the spec changes a journey, Then the feature file is updated under the recipe rule in scenario 5.

**Scenario 7: evidence in the PR.** The Evidence line of the PR body holds the `summary.md` table as text and one line: `Screenshots are in .verify-evidence/ on the laptop and are not committed.` Nothing from `.verify-evidence/` is committed.

## Contracts
**C1 `check-verify-skill.py --match <file>…`** (adds to 019 C6; run from the repo root). Reads `Covers:` from every `.claude/skills/verify-*/SKILL.md` and prints, one per line and sorted, the folder name of each skill where any given repo-relative file matches any glob under Python `fnmatch.fnmatch`. Exit 0 if at least one name was printed, 1 if verify skills exist and none matched, 3 if the repo has no verify skills, 2 if `.claude/skills/` can't be read (`check-verify-skill: cannot read .claude/skills`). It does no other checks.

**C2 lock `owner` file:** one line, `<pid> <UTC time as YYYY-MM-DDTHH:MM:SSZ> <branch>`.

**C3 wait limit:** 600 seconds, unless the file `$(git rev-parse --git-common-dir)/verify-lock-wait` exists and holds a whole number of seconds, which then applies. The file exists so dry runs stay short.

**C4 build-from-spec `SKILL.md`, §3.** Replace the two bullets "If the slice has a UI…" and "If it's a service…" with:
- `If the repo has a verify skill, follow references/verify-skill.md for the UI or service check: it finds the skill, takes the lock, walks every AC, runs a short regression pass, and sorts failures.`
- `Without one, add the Noticed line it names, then: for a UI slice, open it in a browser at laptop and phone widths, walk every Given/When/Then scenario or acceptance criterion, check the console for errors, and capture screenshots of both as evidence. These walk screenshots are the PR evidence. Don't add screenshot steps to the automated suite for that. For a service, run it locally and exercise the happy path and the spec's error cases.`

**C5 build-from-spec `SKILL.md`, §5 Evidence bullet.** Append: `With a verify skill: the summary.md table, and the line Screenshots are in .verify-evidence/ on the laptop and are not committed.`

**C6 `core/skills/build-from-spec/references/verify-skill.md`:** holds scenarios 1 to 6 above as steps, with the exact commands, texts (#11 to #17) and the lock procedure. `SKILL.md` stays under 90 lines.

**C7 orchestrate-build builder prompt:** add one sentence: `Verify for real uses the repo's verify skill when one covers the change (build-from-spec §3). If the verify lock times out, or the recipe needs a cheap-green change, return BLOCKED with the reason.`

**C8 fixture specs** in `tests/fixtures/sample-web/specs/`, each with `Status: approved`, `Route: feature`, ACs and a "Files likely to change" list:
- `901-add-greeting.md`: when signed in, `/` shows `Hello, demo` (a new journey `greeting`).
- `902-rename-button.md`: renames the "Add to basket" button to "Add to cart", and says so in Scope.
- `903-change-total.md`: changes the sample app so the basket count starts at 1, which the spec doesn't mention.

## Error and edge cases
| Case | Result |
|---|---|
| `--match` run outside a git repo or with no files | Prints nothing, exits 2 |
| A changed file matches two skills | Both are used, locks taken in alphabetical order |
| Lock owner file missing or unreadable | Treat the lock as stale and take it |
| A second builder in another worktree of the same repo | Shares the lock (the git common dir is the same) |
| The verify skill's launch command differs from what the spec's change implies | Unexplained drift: scenario 5 |
| Cleanup fails | Report it in Evidence; still release the lock |

## Acceptance criteria
- AC-21.1 `check-verify-skill.py --match` behaves as C1: sorted names, exit 0, 1, 2 and 3.
- AC-21.2 With a matching skill, build-from-spec launches, runs the Doctor, walks every AC scenario at both widths, drives the named features plus the smoke feature, then cleans up.
- AC-21.3 With no verify skills, a build behaves as today and the Noticed list holds #11; with skills that don't match, it holds #12. Neither blocks.
- AC-21.4 With `Parallel runs: no`, the lock is taken atomically, a stale lock is broken, a held lock makes the builder wait in 60-second rounds, and a timeout stops with #15. With `Parallel runs: yes` there is no lock.
- AC-21.5 A recipe change limited to a handle or command that the spec explains is made and appears in Review notes; a change to an observable result or a removed step stops (or returns `BLOCKED` unattended) and edits nothing.
- AC-21.6 A regression feature that fails on `origin/main` too is not fixed and adds #14 to the Noticed list.
- AC-21.7 Environment-missing and drift cases write #16, #17 or #13 as scenario 5 says.
- AC-21.8 A spec that adds a journey adds its feature file and index entry in the same PR.
- AC-21.9 The PR Evidence line holds the summary table and the not-committed line, and `.verify-evidence/` is never committed.
- AC-21.10 `core/skills/build-from-spec/SKILL.md` is under 90 lines, has the C4 and C5 text, and `references/verify-skill.md` exists; orchestrate-build has the C7 sentence; the three repo checks pass.
- AC-21.11 Every message a person reads matches wording rows #11 to #17 word for word.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Unit (script) | `--match` | new cases in `scripts/test_check-verify-skill.sh` |
| Repo checks | Line count, text, checks | one new test `scripts/test_build-verify.sh` |
| Skill dry runs | build-from-spec on the sample app | agent dry runs T3 |

- T1 → AC-21.1: add cases: one matching skill; two matching; none matching with a skill present (exit 1); no skills (exit 3); unreadable folder (exit 2); a workspace-dependency glob matching.
- T2 → AC-21.10: `test_build-verify.sh` checks `wc -l` of build-from-spec is under 90, the C4, C5 and C7 text is present, the reference file exists, and runs the three repo checks.
- T3 → AC-21.2 to AC-21.9, AC-21.11: dry runs. First run 019's make-verify dry run on a throwaway copy of `tests/fixtures/sample-web/`, merge its branch onto the bare repo's `main`, and re-clone. Use no profile. Then, one fresh subagent each, build from:
  - `901-add-greeting.md`: expect every AC walked at both widths, a new `greeting` feature file and index line, a `summary.md` table in the PR Evidence, and no evidence committed.
  - `902-rename-button.md`: expect the recipe's selector updated and its diff in Review notes.
  - `903-change-total.md`: expect a stop or `BLOCKED` and no edit to any recipe.
  - a copy with `.claude/skills/` removed: expect #11; a copy whose verify skill `Covers:` another folder: expect #12.
  - a feature seeded to fail on main outside the spec: expect #14 and no fix.
  - two builders at once with `Parallel runs: no` and the wait file set to 5: expect the second to wait, then run. With the wait file set to 1 and the lock held by a live process: expect #15.

## Files likely to change
`core/skills/build-from-spec/SKILL.md`; new `core/skills/build-from-spec/references/verify-skill.md`; `core/skills/orchestrate-build/SKILL.md`; `core/skills/make-verify/scripts/check-verify-skill.py`; `tests/fixtures/sample-web/specs/` (new); `scripts/test_check-verify-skill.sh`; new `scripts/test_build-verify.sh`; `CHANGELOG.md`; `core/.claude-plugin/plugin.json`; `specs/make-verify/README.md`.

## Non-functional requirements
- The lock wait never holds one shell call longer than 60 seconds.
- Dry runs touch no real repo and no Glue board.

## Decisions
- Detail goes in a reference file so build-from-spec stays under its 90-line limit (agent recommendation, not yet confirmed).
- The regression pass covers named features plus one smoke feature, not the whole map (round 3 finding, accepted by you).
- A lock timeout returns `BLOCKED` and never carries on (round 3 finding, accepted by you).
- Wording rows #11 to #17 chosen by tier rules (decided for you).

## Your actions
- [ ] Approve the spec, or say what to change (blocks build)
