# Verify for real with a repo's verify skill

Used by build-from-spec §3 (spec 021). A verify skill is a folder `.claude/skills/verify-<app>/` written by `make-verify`. It says how to launch the app, check it is healthy (the Doctor), drive it, save evidence and clean up. Texts are referred to by number (`#11`) and are listed word for word under **Texts** at the end; fill the placeholders.

`<base directory>` is the folder the harness reports when build-from-spec loads. Two scripts live next to it:
- the finder: `<base directory>/../make-verify/scripts/check-verify-skill.py`
- the lock: `<base directory>/scripts/verify-lock.sh`

Run every command from the repo root. Nothing here ever blocks a build that has no verify skill.

## 1. Find the skill
Start after merging main (§3, first bullet).
1. Pick `<base>`: the first of `origin/HEAD`, `origin/main`, `origin/master` that `git rev-parse --verify --quiet <ref>` finds.
2. Run `git diff --name-only <base>...HEAD`. If no `<base>` exists, or the diff exits non-zero, use today's steps (§3) and write #31 in Review notes with the reason `could not diff against the default branch`. That is not the same as "no files": don't go on to step 3.
3. Add the files linked or named in the spec's "Files likely to change", as repo-relative paths.
4. Drop every path under `specs/`, `docs/` or `.agents/`, and every `*.md` file.
5. If no file is left, the change has no code to verify: use today's steps, with no Noticed line and no note. Stop here.
6. Run `python3 "<base directory>/../make-verify/scripts/check-verify-skill.py" --match <file> <file>…` and read its exit code:
   - **0**: each printed line is one app; its skill is `.claude/skills/verify-<app>/`. Use every one (a frontend-plus-API change can use two). Go to section 2.
   - **3** (no verify skills in the repo): today's steps, and add #11 to the PR's `Noticed, not touching` list.
   - **1** (skills exist, none cover these files): today's steps, and add #12 to the Noticed list.
   - **Any other exit code, or the script is not there** (an older glue-core): today's steps, no Noticed line, and #31 in Review notes with the reason `finder not found` or `finder failed (exit <n>)`.

None of these blocks the build. The #11 and #12 Noticed lines stay in the PR's list but are not counted in the Glue Note's `<n> items` (build-from-spec, Tell Glue).

## 2. Take the lock
Read each found skill's `Parallel runs:` line. With `Parallel runs: yes` there is no lock: skip to section 3. For each skill with `Parallel runs: no (…)`, in alphabetical order of `<app>`, take its lock before launching it. `<branch>` is this build's branch.
1. Run `"<base directory>/scripts/verify-lock.sh" limit` once and keep the number as `limit` (seconds). Set `waited` to 0.
2. Run `"<base directory>/scripts/verify-lock.sh" take <app> <branch> --wait N` with `N = min(60, limit - waited)`, one shell call per round, then add `N` to `waited`.
   - Exit 0 (`taken`): you hold the lock.
   - Exit 4 (`held by <branch> since <time>`): if `waited` is below `limit`, run the next round. Otherwise stop with #15, naming the holder and time from the `held by` line. Never carry on without the lock.
   - Any other exit: stop with `BLOCKED` and the script's message.
3. Refresh the lock with `"<base directory>/scripts/verify-lock.sh" touch <app> <branch>` at launch, after the Doctor, after each feature and at the start of cleanup. If `touch` exits 1, the lock was lost: stop with #32.
4. When the run finishes or stops for any reason (pass, failure, `BLOCKED`), release every lock you hold, in reverse order: `"<base directory>/scripts/verify-lock.sh" release <app> <branch>`.

A crashed build's lock goes stale after 30 minutes untouched. The user can clear it at once with `verify-lock.sh break <app>`; never run `break` yourself.

## 3. Walk and regress
For each found skill, follow its own sections:
1. **Launch**, then the **Doctor**.
2. **Walk every AC.** Drive every UI or service acceptance scenario of this spec with the skill's Drive recipe. UI steps run at 1280×800 and at 390×844.
3. **Regression pass.** Also drive every feature in the skill's `features/README.md` whose `<feature-id>` appears as a whole word in the spec's Behaviour or Acceptance criteria sections (in the whole spec text if it has neither), plus the first feature listed in `features/README.md` as a smoke check. Drive each feature once.
4. **Evidence** goes where the skill says (`.verify-evidence/` at the repo root, with `summary.md`).
5. **Cleanup.** If Cleanup fails, say so in Evidence, and still release the lock.

## 4. When something fails
If the Doctor or a step fails, relaunch and retry once: run Cleanup, then Launch and the Doctor again. Launch clears `.verify-evidence/`, so drive again every step already driven in this run, not only the one that failed. If it still fails, sort the cause, taking the **first** that fits in this order. "The spec's diff" means this build's code diff: every changed file except the spec and docs.
1. **Environment missing** (an env var, a service, seed data): use today's steps for what can't run, and write #16 or #17 in Evidence.
2. **Unexplained observable change:** the failing step's expected result is something the spec's diff changes and the spec's text doesn't mention. Stop and propose the spec change (§2), or return #29 when unattended. Never edit the recipe.
3. **Recipe out of date:** a handle or command changed and the spec's text explains it (a renamed button, a moved route). Fix only that selector or command in the skill's files, and put the recipe diff in Review notes. Removing a step, or changing an expected result, is a cheap-green change: stop as in 2.
4. **Fails on main too:** a regression-pass feature that the spec doesn't touch fails. Under the same lock, run `git worktree add <temp folder> <base>`, run the verify skill's Cloud setup lines there (for example `npm install`), drive that feature there, then `git worktree remove --force <temp folder>`. If it fails there too, don't fix it: add #14 to the Noticed list and carry on. If the app can't start there, the result is unknown: treat the failure as this build's own (cause 6) and write `could not check main` in Review notes.
5. **Unexplained drift:** the Doctor fails twice for a reason the spec doesn't explain (such as a new dev command): use today's steps, and add #13 to the Noticed list.
6. **App broken by this change:** any other failing check. Fix the code, then verify again.

## 5. Keep the feature map up to date
- If the spec adds a user journey, add its feature file under the skill's `features/` (the same shape as the others) and list it in `features/README.md`, in this PR. Its drive in section 3 proves it.
- If the spec changes a journey, update its feature file under the recipe rule in section 4 (cause 3).

## 6. Evidence in the PR
1. Before copying anything into the PR, run `.claude/skills/verify-<app>/scripts/redact-evidence.py --skill-dir .claude/skills/verify-<app> .verify-evidence`. If it exits with anything but 0 (or can't run), stop before writing the Evidence line: name the file and line it reports, or its exit code and message. Never copy evidence that redaction didn't pass.
2. The PR's Evidence line then holds the `summary.md` table as text and the line `Screenshots are in .verify-evidence/ on the laptop and are not committed.`
3. Screenshots are not redacted: they never leave the laptop. Never commit anything from `.verify-evidence/`; check `git status` before each commit.

## Texts
Each is the chosen text of its row in `docs/designs/make-verify-wording.md`.

### #11

No verify skill: run make-verify

### #12

No verify skill covers these files: run make-verify to add one, or make-verify refresh to update one

### #13

Verify skill out of date: run make-verify refresh

### #14

Fails on main: `<feature>`

### #15

BLOCKED: another build held the verify lock. Holder: `<branch>` since `<time>`.

### #16

Verify not run: `<reason>`

### #17

blocked: seed lacks `<x>`

### #29

BLOCKED: the verify recipe needs a change to an observable result or a removed step. The spec needs a change first.

### #31

Verify skill not used: `<reason>`

### #32

BLOCKED: the verify lock was taken by another build while this one was running.
