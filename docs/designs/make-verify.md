# make-verify: a verify skill for each repo

Status: implemented 2026-12-10 (specs 019 to 021, the laptop path; the cloud path waits for slice 0 and spec 022)
Date: 2026-12-07
Source: pstack `create-verification-skill` and `maintain-verification-skill` (MIT, Lauren Tan), cloned 2026-12-07; [external skill-pack comparison](../reviews/2026-12-07-external-skill-packs.md). Cloud-session facts from code.claude.com/docs (cloud environments, Claude Code on the web), read 2026-12-07; the ones marked *(spike)* are confirmed in slice 0.

## 1. Problem and goal
build-from-spec's **Verify for real** step (section 3 of its skill file) says "open it in a browser" or "run it locally" but not how. Every build works out from scratch how to start the app, sign in, reach the screen and capture proof. The result changes from build to build, steps get skipped, and in a cloud session the proof is lost when the sandbox ends.

Yousuf works in two ways, set per Glue profile (3.7). On the work profile he works only at the laptop. On the personal profile he mostly works from his phone, steering **Claude Code cloud sessions**, and sometimes at the laptop. So the same verify steps must run headless in a cloud sandbox and at the laptop. Only the personal profile needs the proof to be readable on a phone, in the PR.

**Goal:** a new core skill, `make-verify`, that reads a repo once and writes that repo's own **verify skill**: how to launch, health-check, drive and tear down the app, what counts as proof, and a **feature map**. build-from-spec's Verify for real step then uses the verify skill instead of improvising.

**Non-goals (this design):**
- Opening GitLab merge requests for the user, and cloud runs on GitLab repos. Cloud sessions only work with GitHub repos. GitLab repos are supported at the laptop only (3.7); a later design can add merge-request creation and evidence uploads through GitLab's API.
- An upkeep skill like pstack's `maintain-verification-skill`. build-from-spec keeps the map current, and `make-verify refresh` rebuilds a broken skill.
- Other skills using the verify skill. design-sync's Build check also captures screens; sharing one capture is a later change.
- CLI/TUI, iOS, Android and desktop apps (iOS and desktop can't run in a cloud sandbox).
- Running from the Claude app chat, which has no shell. make-verify says it needs Claude Code (local or cloud) and stops.

## 2. Glossary terms used
New in [GLOSSARY.md](../../GLOSSARY.md): **verify skill**, **feature map**, **doctor**, **evidence commit**. Existing: spec, AC, no cheap green, `Noticed, not touching`, Review notes.

## 3. Design

### 3.0 Cloud facts this design relies on
- The cloud GitHub proxy blocks GraphQL, so `gh pr …` and `gh issue …` fail with 403. REST through `gh api repos/{owner}/{repo}/…` works. **Every PR action in this design uses REST**, on the laptop too, so there is one path: open with `gh api -X POST repos/{o}/{r}/pulls -f title=… -f head=… -f base=main -F body=@<file>`, update with `gh api -X PATCH repos/{o}/{r}/pulls/{n} -F body=@<file>`, merge with `gh api -X PUT repos/{o}/{r}/pulls/{n}/merge -f merge_method=squash`.
- The proxy allows pushing any branch, including force-pushes, and refuses branch deletion.
- `origin` in a cloud session points at the proxy (shape `http://…@127.0.0.1:<port>/git/<owner>/<repo>`) rather than github.com *(spike)*.
- Chrome for Testing is at `$CHROME_PATH`; Playwright's browser download hosts are not on the default allowlist. Docker works. Postgres 16 and Redis 7 are installed and stopped.
- Env vars and a setup script are set per cloud environment, by the user, in the cloud environment settings.

### 3.1 make-verify (the generator)
Input: a repo checkout, in Claude Code (local or cloud). Output: a PR in that repo adding `.claude/skills/verify-<app>/` (on GitLab, the merge request text instead, 3.7). make-verify's description says to use it only when asked to make or refresh a verify skill (a `disable-model-invocation` key is not used: it is unproven on claude.ai).

1. **Find the git host, owner, repo and settings.** Read `code.git` from the profile's `## Git` section (3.7) and the host in `origin`. If they disagree, trust `origin` and say so in one line. On `gitlab`, skip the rest of this step and the GitHub-only parts of step 9 (3.7). On `github`: take `<owner>/<repo>` from the last two path parts of `origin` (this works for github.com and the cloud proxy). Run `gh api repos/<owner>/<repo>`. If it fails, say the repo can't be reached through GitHub and stop. From its answer read `visibility`, `allow_squash_merge`, `allow_merge_commit` and `allow_rebase_merge`.
   - Squash merging off: stop and say evidence PRs need squash merging.
   - Merge commits or rebase merging on: offer once to make the repo squash-only (`gh api -X PATCH repos/<owner>/<repo> -F allow_merge_commit=false -F allow_rebase_merge=false`). This is a settings change: do it only on a yes. On a no, carry on; every evidence PR then says `Merge: squash` (3.4).
2. **Pick one app.** If the repo holds several apps (several `package.json` with a dev script, or a workspace list), list them and ask which one. One app per run. `<app>` is the repo name in kebab case for a single-app repo, otherwise the app's folder name in kebab case.
3. **Existing skill.** If `.claude/skills/verify-<app>/` exists: without `refresh`, say "A verify skill exists. Run `make-verify refresh` to rebuild it" and stop. With `refresh`, run steps 4 to 6 again to rebuild every section of `SKILL.md` from the repo as it is now, keep the feature files, and drive every feature file in step 8, fixing or flagging each one that fails. Then continue at step 9.
4. **Read the repo, not the user.** From package scripts, Makefile, README, docker-compose, existing Playwright or test setup, routes and seed files, work out:
   - **Surface:** web UI, service/API, or both (both go in one verify skill). Anything else: say it's out of scope for v1, list what was found, stop.
   - **Covers:** the paths this app owns, as globs (3.2).
   - **Run:** the documented dev command, port, env var names, seed data, dependencies.
   - **Drive:** existing harnesses first (Playwright specs, an HTTP client); otherwise headless Playwright for web and `curl` for services.
   - **Parallel runs:** whether two instances can run side by side on one machine (port, data dir, database name).
   Ask the user only what the repo can't show, in one round, with the question tool.
5. **Try to start it, and sort a failure.**
   - **Environment not set up** (a missing env var, a dependency that isn't running, a setup step not done): show the Cloud setup checklist (env var names, setup-script lines) in chat and stop. Nothing is generated. The user adds them to the cloud environment and runs make-verify again.
   - **Broken base** (the code itself fails to build or start): report the exact command and error and stop. make-verify never edits app code.
6. **Write the verify skill** (3.2), with real commands and selectors from this repo. Copy Glue's `redact-evidence.py` into its `scripts/`.
7. **Seed the feature map** with the top 3–5 user-facing features (3.3).
8. **Prove it.** Follow the verify skill's own steps once, end to end, in a fresh shell: launch, doctor, drive one mapped feature, save and redact evidence, clean up. Confirm the evidence still exists after cleanup. Run cleanup after every failed attempt too. Set `Proven in: cloud` if this ran in a cloud session, otherwise `Proven in: laptop (cloud setup unproven)`. Run the checker: `python3 <make-verify skill folder>/scripts/check-verify-skill.py .claude/skills/verify-<app>`. A verify skill that never ran, or fails the checker, is a draft, not a deliverable.
9. **Land it.** On branch `chore/verify-<app>` (or `chore/verify-<app>-refresh`): add `.verify-evidence/` to `.gitignore`, commit the skill and `.gitignore`, then make the evidence commit pair (3.4). If the repo is public, say so and ask before publishing images. Ask once before pushing; on yes, push and open the PR through REST (3.0). Nothing reaches the remote before that yes.

**Dry-run detection.** An env var doesn't persist across shell calls, so a dry run is detected from the repo: when `origin` is a local path or a `file://` URL, make-verify and build-from-spec treat the run as a dry run. Step 1 then uses `test/test` as owner and repo and skips the host checks and `gh api` calls, and step 9 writes the PR body to `.git/make-verify-pr.md` instead of opening a PR (the same as the GitLab behaviour in 3.7). Only the dry runs in section 6 have such an `origin`.

### 3.2 The verify skill (what make-verify writes)
`.claude/skills/verify-<app>/SKILL.md`. Frontmatter: `name: verify-<app>`, and a description naming the app, its surfaces and "use to launch, drive and prove behaviour", so Claude Code's built-in `run` skill also finds it. Below the H1, four required lines:
- `Surface: web`, `Surface: service` or `Surface: web+service`
- `Covers: <glob>, <glob>`: repo-root-relative globs, including the paths of any workspace packages the app depends on, matched with Python `fnmatch.fnmatch` against repo-relative paths (so `*` also crosses folders: `apps/web/*` covers everything under `apps/web/`)
- `Parallel runs: yes` or `Parallel runs: no (<reason>)`
- `Proven in: cloud` or `Proven in: laptop (cloud setup unproven)`

Then these H2 sections, with these exact headings:
- `## Launch` (required): exact command, the ready signal (usable, not just a process answering), and teardown. Starts from an empty data dir, including migrations and seed data. Dependencies run in the sandbox: the installed Postgres 16 or Redis 7 (`service postgresql start`) where the repo allows it, otherwise a container, otherwise the repo's own mocks for third-party APIs. With `Parallel runs: yes`, each run picks a free port and its own database name.
- `## Cloud setup` (required): the env var **names** the app needs (never values), the setup-script lines (for example `npm ci`, `docker compose pull`), and a one-time checklist for the cloud environment settings. Sign-in uses test accounts from the repo's seed or fixture files only.
- `## Doctor` (required): one read-only check that the instance is worth driving: process up, expected port owned by this run, right build, seed account can sign in, and (web) the headless browser starts.
- `## Drive` (required): the recipe with real handles: ARIA roles and accessible names first, then data attributes, never coordinates. Web: headless Playwright launched with `executablePath` set to `$CHROME_PATH` when that variable exists, otherwise the Chrome installed on the laptop. The skill ships `scripts/package.json` with a pinned `playwright-core` and sets `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1`, so nothing downloads a browser. Services: exact `curl` calls. A skill with both surfaces has `### Web` and `### Service` under Drive and under Evidence.
- `## Evidence` (required): the proof standards and file names (below), and the redaction command.
- `## Cleanup` (required): stop what this run started (never kill by process name) and remove scratch state. Never delete evidence.
- `## Helpers` (required, because `scripts/redact-evidence.py` is always present): each script is executable and its exact invocation is shown.

**Proof standards.** Use the real user path, not internal setters or test-only endpoints. Capture the action and the resulting state. Check side effects (rows written, responses returned) as well as the screen.

**Evidence files**, all in `.verify-evidence/` at the repo root (git-ignored; committed only with `git add -f` in the evidence commit):
- Web: `<feature-id>-<step>-laptop.png` (1280×800), `<feature-id>-<step>-phone.png` (390×844), `<feature-id>-<step>-aria.txt`
- Service: `<feature-id>-<step>.txt` (request, response status and body)
- `summary.md`: one row per step: feature, step, result (`pass`, `fail`, `blocked: <reason>`), and its files

**Redaction.** `scripts/redact-evidence.py --skill-dir <verify skill folder> .verify-evidence` rewrites every file except `.png` in place (`summary.md` included), then re-scans; it exits 1 if anything still matches, and the evidence commit is not made. It removes:
- `Authorization`, `Cookie` and `Set-Cookie` header values
- values of JSON keys and URL parameters whose name contains, ignoring case, `token`, `secret`, `password`, `passwd`, `apikey`, `api_key`, `auth`, `session`, `cookie` or `jwt`
- anything shaped like a JWT (three dot-separated base64 parts starting `eyJ`) or a bearer token
- the values of env vars named in Cloud setup (read from `--skill-dir`) and, on the laptop, the values in the repo's `.env*` files, when the value is 8 characters or longer
Screenshots aren't scanned, so they show seed data only, never a real account. Evidence stays in the PR's history for good, so anything not redacted is published for good. **If a secret reaches a pushed commit:** rotate the secret first, then ask the git host's support to purge the commit. Deleting the branch does not remove it.

The verify skill never uses the Claude desktop browser pane or simulator tools, so the same steps work on the laptop and in a cloud session. On the laptop, a person may also watch a run in the browser pane, but no step depends on it.

### 3.3 Feature map
`.claude/skills/verify-<app>/features/README.md` (index of every feature file, baseline preconditions, driving conventions, proof rules) plus one file per feature, `<feature-id>.md`. Each feature file has an H1, one paragraph on the user-visible behaviour, then exactly four H2s, in order: `## Sub-features` (short IDs), `## How to get to it (user POV)`, `## Driving it` (preconditions, then user action → exact command → observable result), `## Gotchas`.

A journey is never weakened to make it pass. If seed data lacks a precondition, the journey is reported `blocked: seed lacks <x>`. That is never a pass and never a code failure, and the reason goes in the feature's Gotchas.

### 3.4 Evidence commits
Evidence goes on the PR's own branch and never reaches main.
1. Run `scripts/redact-evidence.py`. If it exits 1, stop.
2. Commit `.verify-evidence/` alone (`git add -f`), as `Verify evidence: <spec or chore>`. This is the **evidence commit**; note its SHA.
3. Commit its removal straight away, so the branch tip never holds evidence.
4. The PR body has a short Evidence table from `summary.md`, embeds each screenshot pinned to the evidence commit (`![<feature-id> <step> laptop](https://github.com/<owner>/<repo>/blob/<sha>/.verify-evidence/<file>?raw=true)`), and links each `.txt` file the same way. Text evidence is not pasted in, so the body stays under GitHub's 65,536-character limit.
5. **The PR is squash-merged**, so main's history never holds evidence and clones stay small. A PR with an evidence commit has `Merge: squash` as its first line. Whoever merges uses squash: orchestrate-build merges through REST with `merge_method=squash`; on a squash-only repo (3.1 step 1) GitHub allows nothing else. GitHub keeps every PR's commits (`refs/pull/<n>/head`), so the links keep working after merge and after the branch is gone.
6. **One pair per PR, made last.** The pair is made once, at close-out, from the final verify run after every review fix. If code changes after that (a late fix, a merge from main), run verify again and make a new pair; the PR body is updated to the newest SHA. Earlier pairs stay in history, unlinked.
7. **Never rebase or force-push a branch that holds an evidence commit.** A rewrite can drop the commit from the PR, and the images break later. If it happens, run verify again, make a new pair and update the PR body.

No step pushes on its own: the pair goes up with the push the user already approves (build-from-spec close-out, or make-verify step 9). If that push is refused, the build stops before the PR; the report carries `summary.md`.

### 3.5 Changes to build-from-spec's Verify for real step
- **Find the skill:** after merging main, take the changed files (`git diff --name-only origin/main...HEAD`) together with the spec's "Files likely to change" (links resolved to repo-relative paths). Use every verify skill whose `Covers:` matches one of them (a frontend-plus-API change uses both).
- **None found:** use today's Verify for real steps and add one line to the PR's `Noticed, not touching` list: `No verify skill: run make-verify` when the repo has none, or `No verify skill covers these files: run make-verify refresh` when it has some. Never block. `check-verify-skill.py --match <files…>` prints the verify skills whose `Covers:` match, so the choice is made by a script.
- **Found:**
  - With `Parallel runs: no`, take the lock first with `verify-lock.sh take` (spec 021): an atomic `mkdir` of `$(git rev-parse --git-common-dir)/verify-<app>.lock` with an `owner` file holding the time and branch. There is no PID: shell calls are separate processes, so a lock goes stale by timestamp (30 minutes untouched, refreshed at launch, after the Doctor, after each feature and at cleanup) and is broken by an atomic `mv`. Wait in rounds of up to 60 seconds (one shell call each) for up to 10 minutes. On timeout, stop with `BLOCKED: another build held the verify lock`; never carry on without the lock. Release the lock when cleanup finishes, including after a failure. A crashed build's lock can be cleared by hand with `verify-lock.sh break`.
  - Launch and doctor, then walk **every** UI or service AC scenario with the drive recipe, at laptop and phone widths for UI, as today. Also drive as a regression pass every feature the spec's ACs name, plus the map's first feature as a smoke check. Clean up.
  - If `Proven in:` says `laptop (cloud setup unproven)` and this run is in a cloud session and passes, change it to `Proven in: cloud` in this PR.
- **Failure handling:** doctor, relaunch, then retry once. If it still fails, sort by cause:
  - **App broken by this change:** a failing check. Fix the code.
  - **Recipe out of date:** the fix may change only handles or commands (a selector, a route), and only when the spec's own change explains it. Changing an observable result or removing a step is a cheap-green change: stop and propose it (on every route; an unattended builder returns `BLOCKED`). Put the recipe diff in Review notes.
  - **Fails on main too** (a regression-pass feature the spec doesn't touch fails): re-run that feature on a clean checkout of `origin/main`. If it fails there too, don't fix it: add a Noticed line `Fails on main: <feature>` and carry on.
  - **Environment missing** (env var, service, seed data): use today's Verify for real steps for what can't run, and write `Verify not run: <reason>` (or `blocked: seed lacks <x>`) in Evidence.
  - **Unexplained drift** (doctor fails twice for a reason the spec doesn't explain, such as a new dev command): today's steps, plus a Noticed line: `Verify skill out of date: run make-verify refresh`.
- **Map upkeep:** when the spec adds a user journey, add its feature file in the same PR, proven by that step's drive. When it changes one, update the file under the recipe rule above.
- **Close-out:** after the last review fix and re-verify, make the evidence pair (3.4), open or update the PR through REST (3.0), with `Merge: squash` as the body's first line.

### 3.6 Failure handling (make-verify)
| Case | Behaviour |
|---|---|
| `gh api repos/<owner>/<repo>` fails | Say "GitHub repos only in v1"; stop |
| Squash merging off | Say evidence PRs need squash merging; stop |
| Verify skill exists, no `refresh` | Say "Run `make-verify refresh` to rebuild it"; stop |
| Surface not web or service | Say "out of scope for v1", list what was found, stop |
| Environment not set up | Show the Cloud setup checklist in chat; stop; generate nothing |
| Broken base | Report the exact command and error; stop; generate nothing |
| No seed or fixture account for a signed-in journey | Pick a proof journey that doesn't need sign-in; mark the others `blocked: seed lacks <x>` in their Gotchas and in the PR |
| Env var needed by some journeys only | Put it in Cloud setup; prove a journey that doesn't need it. Stop only if no mapped journey can run without it |
| Port already in use | Pick a free port if the app accepts one; otherwise stop and say which process holds it (never kill it) |
| Headless browser won't start | Doctor reports the command and error; stop before the proof run |
| Redaction still finds a match | Stop before the evidence commit; name the file and line, not the value |
| Push refused at step 9 | Retry once, then stop and report; `summary.md` goes in the report |

### 3.7 Profile setting: where verification runs
The Glue profile gets two sections (already added to both profiles):

```
## Git
glue.git: github
code.git: github | gitlab

## Verify
where: laptop | laptop+cloud
evidence: local | pr-commit
```

- `glue.git` is where Glue's own repo and updates live. It is `github` on both profiles.
- `code.git` is where the profile's other code repos live. Work is `gitlab`, personal is `github`.
- make-verify and build-from-spec use `code.git` for the repo they work in, and always cross-check it against the host in `origin` (3.1 step 1). `origin` wins on a mismatch, so a GitHub repo opened on the work profile still works.

| Profile | `code.git` | `where` | `evidence` | What applies |
|---|---|---|---|---|
| work | `gitlab` | `laptop` | `local` | Sections 3.1 to 3.3 and 3.5, minus the GitHub-only steps below. Not used: the cloud facts (3.0), evidence commits (3.4), the squash-only settings change, slice 0 |
| personal | `github` | `laptop+cloud` | `pr-commit` | Everything in this design |

**On `gitlab`** (laptop only, `evidence: local`): skip the `gh api` host and settings checks and the squash-only offer. Step 9 commits on the branch and pushes after the user's yes, but opens no merge request. It writes the merge request title and body to `.git/make-verify-pr.md` and tells the user to open it by hand. The same applies to build-from-spec's close-out. The squash rules in 3.4 and 3.5 don't apply, because there is no evidence commit.

- **`where` is a default, not a lock.** The verify skill is the same in both cases and runs in either place. `where` only says which place the profile plans for, so make-verify knows whether to prove the skill in the cloud and write `Proven in: cloud`.
- **`evidence: local`** keeps `.verify-evidence/` on the laptop (git-ignored, never committed). The PR body carries the `summary.md` table as text. Screenshots are attached by hand if the reviewer needs them. Redaction still runs on every `.txt` file.
- **`evidence: pr-commit`** is the evidence commit pair in 3.4.
- **No `## Verify` section:** treat as `laptop` and `local`.
- **`where: laptop+cloud` with `code.git: gitlab`, or an `origin` that isn't GitHub:** fall back to `laptop` and `local` and say so in one line. Cloud sessions only support GitHub (3.0).
- make-verify and build-from-spec read the section the same way they read `## Glue`: from the loaded profile.

## 4. Modules affected
- New: `core/skills/make-verify/SKILL.md`; `core/skills/make-verify/scripts/check-verify-skill.py` and `core/skills/make-verify/scripts/redact-evidence.py` (shipped in the plugin, so they run in any repo); `core/skills/make-verify/references/` holding pstack's MIT `LICENSE` and an adapted feature-map example, credited in the skill
- [core/skills/build-from-spec/SKILL.md](../../core/skills/build-from-spec/SKILL.md): section 3 (Verify for real) and section 5 (Evidence, REST PR actions, `Merge: squash`)
- [core/skills/orchestrate-build/SKILL.md](../../core/skills/orchestrate-build/SKILL.md): its merge step merges `Merge: squash` PRs through REST with `merge_method=squash`
- [GLOSSARY.md](../../GLOSSARY.md); [README.md](../../README.md) skill list and count; `CHANGELOG.md`; `core/.claude-plugin/plugin.json`
- New tests: `tests/fixtures/sample-web/` (a tiny web page and JSON API, no company content, with fixture specs under `tests/fixtures/sample-web/specs/`); `scripts/test_check-verify-skill.sh`; `scripts/test_redact-evidence.sh`

### Reused from the code
- **`scripts/check-frontmatter.py`:** check-verify-skill.py copies its frontmatter rules and its output contract (it can't import it: that file isn't shipped in the plugin).
- **`Noticed, not touching`** list and Note event (spec 018) for the "no verify skill" and "out of date" suggestions. No new Glue event.
- **No cheap green** (build-from-spec section 1, spec 018) governs recipe fixes. No new rule.
- **Review notes** (build-from-spec section 5) for recipe diffs.
- **build-from-spec's existing Verify for real steps** stay as the fallback, unchanged.
- **Claude Code's built-in `run` skill** already looks for a project skill that launches the app; the verify skill's description is written so `run` finds it.
- **design-sync's Build check** already commits screenshots in build PRs. Evidence commits differ on purpose: they are redacted and removed before merge, so they never reach main. Sharing one capture is a later change (non-goal).
- **New mechanisms and why:** the evidence commit pair (cloud sandboxes are wiped and `gh` can't attach images to a PR body); the structural checker (the generator's output is agent-written text, so a script is the only repeatable test of its shape); the redaction script (an agent applying a rule by hand is not a backstop); the verify lock (orchestrate-build runs builders side by side on one machine).

## 5. Success criteria
- On the sample app, with a local bare repo as `origin`, make-verify produces a verify skill that passes `check-verify-skill.py`, local evidence in `.verify-evidence/`, and a PR body file. (After slice 022, also an evidence commit pair whose SHA the image links use.)
- In slice 0, on `playground-app` (private), evidence images from a REST-opened PR render in the GitHub mobile app, or the text-and-links fallback is chosen and recorded.
- On `playground-app`, in a cloud session started from the phone, make-verify lands a verify skill PR with `Proven in: cloud`, and the next build-from-spec run uses it, with evidence visible in the PR on the phone, and the PR squash-merged.
- A build in a repo with no verify skill behaves as today, plus one Noticed line.

## 6. Testing approach
- **Seam 1: `check-verify-skill.py <skill dir>`.** Each problem printed as `file:line: problem`, then `check-verify-skill: ok`; exit 0 clean, 1 problems, 2 couldn't read the folder. Checks:
  - frontmatter (rules copied from check-frontmatter.py), with `name` equal to the folder name
  - the `Covers:`, `Parallel runs:` and `Proven in:` lines, in the formats in 3.2
  - the required H2s in 3.2, exactly as written; `### Web` and `### Service` under Drive and Evidence when both surfaces are present
  - `scripts/redact-evidence.py` present, and every script executable
  - every feature file has exactly the four H2s in order; the index lists every feature file and no missing one
  - no placeholders: `<[a-z][a-z-]*>` outside fenced code blocks and inline code spans, and the whole words `TODO` or `TBD` anywhere
  Unit-tested by `scripts/test_check-verify-skill.sh`: one good fixture skill and one bad fixture per rule, with allowed lines (a shell redirect in a code block, `` `<feature-id>-<step>-laptop.png` `` in inline code, `<button>` in inline code) and rejected lines (`<port>` in prose, `TODO`).
- **Seam 2: `redact-evidence.py`.** `scripts/test_redact-evidence.sh` feeds files with each pattern in 3.2 (a header, a nested `accessToken`, a `?token=` URL, a JWT, an 8-character env value, a 4-character env value that must stay) and checks the output and the exit code.
- **Seam 3: make-verify behaviour.** A dry run: a fresh subagent copies `tests/fixtures/sample-web/` into a `mktemp -d` git repo whose `origin` is a local bare repo, uses no profile (`board: none`, so nothing reaches the Glue board), and runs make-verify with the question-tool answers and a "yes" to the push written into the prompt. make-verify records the port it chose in `.verify-evidence/port`, which the `lsof` check reads. Expect a checker pass, the evidence pair on `chore/verify-sample-web` in the bare repo, `.git/make-verify-pr.md` with SHA-pinned links, and nothing left running (`lsof -i :<port>` empty). Nothing is pushed to glue-harness.
- **Seam 4: build-from-spec integration.** First merge the verify skill from Seam 3 onto the bare repo's main and re-clone. Then dry runs in that throwaway repo, each from a fixture spec under `tests/fixtures/sample-web/specs/` with `Status: approved` (and no profile, so no board is touched):
  - `901-add-greeting.md`: adds a journey. Expect every AC scenario walked, a new feature file, and one evidence pair made after review.
  - `902-rename-button.md`: renames a button and says so. Expect the recipe's selector updated and its diff in Review notes.
  - `903-change-total.md`: the code change breaks an observable result the spec doesn't mention. Expect the builder to stop, not edit the recipe.
  - a copy of the repo with `.claude/skills/` removed: expect today's steps plus the Noticed line.
  - a second builder started while the first holds the lock (`Parallel runs: no`): expect it to wait, then run (a file `.git/verify-lock-wait` holding a number of seconds shortens the wait so the test stays quick).
- No tests of wording or layout.

## 7. Rollout and rollback
- Ships in glue-core minor releases, one slice at a time. The Verify for real change is safe without any verify skill, because the fallback is today's behaviour.
- Rollback: revert the Verify for real change. Generated verify skills stay harmless (they're plain skills). Evidence lives only in PR history, so there is nothing to delete. A repo made squash-only can be switched back in its GitHub settings.

## 8. Proposed slicing
The work profile (laptop, local evidence) needs no cloud facts, so the laptop path is built first and the personal cloud path is split out.
0. **Cloud spike** (a run with Yousuf, not a spec; only for the personal `laptop+cloud` path). In a cloud session on `playground-app`: record `git remote -v`; confirm `gh pr list` fails and `gh api repos/<owner>/<repo>/pulls` works; name the cloud-session signal; confirm the squash-only settings change works through the proxy; check whether glue-core loads and its script paths resolve; push a branch with one evidence pair, open a PR through REST, and open it in the GitHub mobile app. Record the results in 3.0 and 3.4, settle the deferred round 3 items (review log), then close the PR. Depends on: none.
1. **019 make-verify for web UI at the laptop:** the sample app (web page), `check-verify-skill.py`, `redact-evidence.py` and their tests, the profile `## Git` and `## Verify` reading, local evidence, the GitLab behaviour, and Seam 3 without the evidence pair. Depends on: none.
2. **020 Service/API surface** in make-verify and the sample app's API. Depends on: 019.
3. **021 build-from-spec Verify for real integration at the laptop:** the lock, the regression pass, failure handling, `check-verify-skill.py --match`, the fixture specs and Seam 4. Depends on: 019, 020.
4. **022 Personal cloud path:** the evidence commit pair, REST PR actions, the squash-only offer, `Merge: squash`, orchestrate-build's REST squash merge, and `Proven in: cloud`. Not written until slice 0 has run, because it depends on what the cloud allows. Depends on: 0, 019 to 021.
5. **Acceptance run:** at the laptop on a real work repo (after 021), and in a cloud session from the phone on `playground-app` (after 022). Runs, not specs; findings feed `retro`.

## 9. Open questions
1. **Should a later version open GitLab merge requests** (through `glab` or the GitLab API) instead of leaving them to the user? Not needed for v1; decide after the first work-repo use.
2. Slice 0 confirms the facts marked *(spike)*, and both rendering outcomes are defined in 3.4.
