# 019 · make-verify: verify skills for web UI apps, at the laptop

Status: draft
Route: feature
Estimate: 3 h agent time, approval to merged PR (estimate)
Depends on: none
Ships in: glue-core 0.4.0
Design: [docs/designs/make-verify.md](../../docs/designs/make-verify.md) (sections 3.1 to 3.3, 3.7); wording: [docs/designs/make-verify-wording.md](../../docs/designs/make-verify-wording.md)

## Summary
- After this slice, `make-verify` reads a web app's repo once and writes that repo's own verify skill: how to launch it, check it is healthy, drive it, and what counts as proof.
- It works at the laptop, on GitHub and GitLab repos, and keeps evidence on the laptop.
- Two scripts, a structure checker and a redaction script, make the result testable and safe to show.
- Nothing uses the verify skill yet (slice 021). Services and cloud evidence come later (020, 022).
- Status: Waiting for your sign-off.

## Scope
A new skill, `make-verify`, that writes `.claude/skills/verify-<app>/` for a web UI app and lands it as a branch, plus the checker, the redaction script, a sample web app for tests, and the profile `## Git` and `## Verify` reading.

## Out of scope
- Service/API apps (020). Both-surface and service-only apps stop with wording #6 until then.
- build-from-spec using the verify skill, the lock, `--match` (021).
- Evidence commits, REST PR actions, squash settings, cloud runs (022). With `evidence: pr-commit`, make-verify behaves as `local` and prints wording #18.
- Opening GitLab merge requests; an upkeep skill; CLI, iOS, desktop apps.

## Behaviour
Terms: **verify skill**, **feature map**, **doctor** as in `GLOSSARY.md`. "Profile" means the loaded profile skill. Texts quote the wording table by row.

**Scenario 1: host and settings (step 1)**
- Given the profile has `code.git: gitlab`, When make-verify starts, Then it makes no `gh` call and skips to step 2.
- Given `code.git: github` and `origin` is `github.com/<owner>/<repo>`, Then it runs `gh api repos/<owner>/<repo>`; if that fails it prints #1 and stops.
- Given the profile and `origin` disagree, Then it prints #2 once and uses the host in `origin`.
- Given the profile has no `## Git` section, Then the host comes from `origin` alone.
- Given `origin` is a local path or a `file://` URL (a dry run), Then owner and repo are `test/test`, no host call is made, and step 9 follows the GitLab behaviour (#10).

**Scenario 2: pick one app (step 2).** Given several folders each have a `package.json` with a `dev` or `start` script (or the root `package.json` lists `workspaces`), When make-verify starts, Then it lists them and asks which one. `<app>` is the repo name in kebab case for a single-app repo, otherwise the chosen folder name in kebab case.

**Scenario 3: existing skill (step 3).** Given `.claude/skills/verify-<app>/` exists and the call has no `refresh`, Then make-verify prints #5 and stops. With `refresh`, it runs steps 4 to 6 again to rewrite every section of `SKILL.md`, keeps the feature files, drives every feature file in step 8 (a failing feature is fixed if the cause is a stale selector or command, otherwise reported), then continues at step 9 on branch `chore/verify-<app>-refresh`.

**Scenario 4: read the repo (step 4).** make-verify reads package scripts, Makefile, README, docker-compose, existing Playwright or test setup, routes and seed files. It decides: surface (`web`; anything else prints #6 and stops), the `Covers` globs, the run command, port, env var names, seed data, dependencies, how to drive, and whether two instances can run side by side. It asks the user only what the repo can't show, in one round.

**Scenario 5: try to start it (step 5).**
- Given a missing env var, stopped dependency or unrun setup step, Then it prints #7 with the Cloud setup checklist and stops. Nothing is generated.
- Given the code fails to build or start, Then it prints #8 and stops. It never edits app code.

**Scenario 6: write the skill and the map (steps 6 and 7).** It writes the verify skill (contract C3) with real commands and selectors, copies `scripts/redact-evidence.py` from the make-verify skill folder into the new skill's `scripts/` (executable), writes `scripts/package.json` (C3), and seeds the feature map with the 3 to 5 most user-facing features (C4).

**Scenario 7: prove it (step 8).** In a fresh shell it follows the new skill's own steps once: launch, doctor, drive one mapped feature at 1280×800 and 390×844, save evidence to `.verify-evidence/`, redact, clean up. It confirms the evidence files still exist after cleanup, and also runs Cleanup after any failed attempt. It writes `Proven in: laptop (cloud setup unproven)`, then runs `check-verify-skill.py` on the new folder. A skill that never ran, or fails the checker, is reported as a draft and not committed.

**Scenario 8: land it (step 9).**
- It creates branch `chore/verify-<app>` (or `-refresh`), adds `.verify-evidence/` to `.gitignore`, and commits the skill and `.gitignore`.
- It asks #9. On a yes it pushes. Nothing reaches the remote before that.
- On a GitHub host (not a dry run) it opens the PR with `gh api -X POST repos/<owner>/<repo>/pulls -f title=… -f head=… -f base=main -F body=@<file>`.
- On any other host, or a dry run, it opens nothing, writes the title and body to `.git/make-verify-pr.md` (C8) and prints #10.
- If the profile's `evidence` is `pr-commit`, it prints wording #18 once and carries on as `local`.

## Contracts
**C1 make-verify skill:** `core/skills/make-verify/SKILL.md`. Frontmatter: `name: make-verify`, a one-line `description` (no `<`, `>`, or `: `), `disable-model-invocation: true`. Calls: `make-verify` and `make-verify refresh`. In a chat with no shell (the Claude app), it says it needs Claude Code and stops. Shipped files: `scripts/check-verify-skill.py`, `scripts/redact-evidence.py`, `references/` (pstack's MIT `LICENSE`, one feature-map example, credit line).

**C2 profile reading.** From the loaded profile: `## Git` keys `glue.git` and `code.git` (`github` or `gitlab`); `## Verify` keys `where` and `evidence`. A missing section or key means: `code.git` from `origin` (host `github.com` or the shape `http://…@127.0.0.1:<port>/git/<owner>/<repo>` is `github`; any other host is treated as `gitlab`), `where: laptop`, `evidence: local`.

**C3 verify skill** at `.claude/skills/verify-<app>/`:
- `SKILL.md` frontmatter: `name: verify-<app>`; `description` naming the app, its surface and "use to launch, drive and prove behaviour".
- Below the H1, these four lines, in this order: `Surface: web`; `Covers: <glob>, <glob>` (repo-relative globs, matched with Python `fnmatch.fnmatch`, so `*` crosses folders, including the paths of workspace packages the app depends on); `Parallel runs: yes` or `Parallel runs: no (<reason>)`; `Proven in: laptop (cloud setup unproven)`.
- These H2s in this order: `## Launch`, `## Cloud setup`, `## Doctor`, `## Drive`, `## Evidence`, `## Cleanup`, `## Helpers`.
  - Launch: command, ready signal (usable, not just a process answering), teardown; starts from an empty data dir; with `Parallel runs: yes`, a free port and its own database name each run.
  - Cloud setup: env var names as bullets ``- `NAME`: what it is`` (never values), setup-script lines, a one-time checklist. Test accounts only from the repo's seed or fixture files.
  - Doctor: one read-only check: process up, expected port owned by this run, right build, seed account can sign in, headless browser starts.
  - Drive: handles in order: ARIA role and accessible name, then data attribute, never coordinates. Headless Playwright with `executablePath` `$CHROME_PATH` if set, otherwise the Chrome installed on the laptop.
  - Evidence: proof standards (real user path, action and resulting state, side effects checked), the file names in C5, the redaction command `scripts/redact-evidence.py --skill-dir .claude/skills/verify-<app> .verify-evidence`.
  - Cleanup: stop what this run started (never by process name), remove scratch state, never delete evidence.
  - Helpers: each script, executable, with its exact invocation.
- `scripts/redact-evidence.py` (executable) and `scripts/package.json` with a pinned `playwright-core` version and `"env"` note `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1` in Launch.

**C4 feature map:** `features/README.md` lists every feature file as one bullet `- [<feature-id>](<feature-id>.md): <one line>` plus baseline preconditions, driving conventions and proof rules. Each `features/<feature-id>.md` has an H1, one paragraph of user-visible behaviour, then exactly these H2s in order: `## Sub-features`, `## How to get to it (user POV)`, `## Driving it`, `## Gotchas`. `<feature-id>` matches `[a-z0-9]+(-[a-z0-9]+)*`. A journey whose seed data lacks a precondition is reported `blocked: seed lacks <x>` (wording #17) in its Gotchas, never as a pass.

**C5 evidence** in `.verify-evidence/` at the repo root (git-ignored): `<feature-id>-<step>-laptop.png` (1280×800), `<feature-id>-<step>-phone.png` (390×844), `<feature-id>-<step>-aria.txt`, and `summary.md`: a Markdown table with header `| feature | step | result | files |`, one row per step, `result` one of `pass`, `fail`, `blocked: <reason>`.

**C6 `check-verify-skill.py <skill dir>`** (Python 3.9+, standard library only, no network). Prints each problem as `file:line: problem`, then `check-verify-skill: ok` if none. Exit 0 clean, 1 problems, 2 folder unreadable (`check-verify-skill: cannot read <dir>`). Checks and messages:

| Check | Problem text |
|---|---|
| Frontmatter rules copied from `scripts/check-frontmatter.py` (it cannot import it) | as that script |
| `name` equals the folder name | `name does not match folder` |
| The four header lines, in the C3 formats | `missing or malformed line: <Surface\|Covers\|Parallel runs\|Proven in>` |
| The seven H2s in C3, exact text and order | `missing section: <heading>` |
| `scripts/redact-evidence.py` exists, every file in `scripts/` is executable (except `package.json`) | `script missing or not executable: <file>` |
| Each feature file has the four H2s in order; the index lists every feature file and none missing | `feature file problem: <file>` |
| No `<[a-z][a-z-]*>` outside fenced code blocks and inline code spans; no whole word `TODO` or `TBD` anywhere | `placeholder: <text>` |

**C7 `redact-evidence.py [--check-only] [--skill-dir DIR] DIR`** (same language rules). Rewrites every file under `DIR` except `*.png` in place, then re-scans. With `--check-only` it rewrites nothing and only scans, so any match exits 1. Replacement text is `[redacted]`. Rules, with pattern names used in output:
- `header`: the value of `Authorization`, `Cookie` and `Set-Cookie` lines (name matched ignoring case).
- `json-key`: the string or number value of any JSON key whose name contains, ignoring case, `token`, `secret`, `password`, `passwd`, `apikey`, `api_key`, `auth`, `session`, `cookie` or `jwt`.
- `url-param`: the value of a URL query parameter whose name contains one of those words.
- `jwt`: `eyJ` followed by two more dot-separated base64url parts. `bearer`: `Bearer <token>`.
- `env-value`: any value of 8 or more characters of an env var named in the skill's `## Cloud setup` bullets (read from `--skill-dir`), taken from the process environment and from `.env*` files in the current folder. Values under 8 characters are left.
Output: for any match that survives, `<file>:<line>: <pattern-name>` (never the value) and exit 1. Exit 0 if clean, 2 if `DIR` is unreadable.

**C8 `.git/make-verify-pr.md`:** line 1 is the title, `Verify skill: <app>` (or `Verify skill refresh: <app>`); line 2 blank; then the body: a `## Summary` of one line, a `## Evidence` table copied from `summary.md`, and `Screenshots are in .verify-evidence/ on the laptop and are not committed.`

**C9 sample app** `tests/fixtures/sample-web/` (no company content, no dependencies): `package.json` (`start` runs `node server.js`), `server.js`, `README.md`. Env `PORT` (default 4317), `DATA_DIR` (default `./data`, created if missing, holds `basket.json`). Routes: `GET /health` → 200 `ok`. `GET /` → 200 HTML with `<h1>Sample shop</h1>`, a list of items Tea (`tea`) and Coffee (`coffee`) each with an "Add to basket" button posting to `POST /basket/add` (field `item`), `<p role="status">Basket: <n></p>`, and `Signed in as demo@example.test` when signed in. `GET /login` → form with fields labelled "Email" and "Password" and a button "Sign in". `POST /login` with seed user `demo@example.test` / `demo-pass` → 303 to `/` and cookie `sid`; otherwise 401 with the text "Wrong email or password". `POST /basket/add` without a valid `sid` → 303 to `/login`; with one → adds the item and 303 to `/`.

## Error and edge cases
| Case | Result |
|---|---|
| No `gh` or `gh api` fails on a GitHub host | #1, stop |
| Surface is service or both | #6 with what was found, stop |
| Two apps, user doesn't choose | Stop and ask again; generate nothing |
| No seed or fixture account for a signed-in journey | Prove a journey that needs no sign-in; mark the others `blocked: seed lacks <x>` in their Gotchas and the PR |
| Env var needed by some journeys only | Put it in Cloud setup; prove a journey without it; stop only if none can run without it |
| Port in use | Use a free port if the app accepts one, else stop and name the holder (never kill it) |
| Headless browser won't start | Doctor prints the command and error; stop before the proof run |
| Redaction exits 1 | Stop before committing; name file and line, never the value |
| Push refused | Retry once, then stop and report with `summary.md` |
| `check-verify-skill.py` problems | Fix and rerun once; if still failing, report as a draft, commit nothing |

## Acceptance criteria
- AC-19.1 `core/skills/make-verify/SKILL.md` exists with the C1 frontmatter and passes `check-frontmatter.py`, `check-shared.py` and `check-names.sh`.
- AC-19.2 Reading the profile follows C2, including the no-section defaults and the `origin` override with #2.
- AC-19.3 With `code.git: gitlab` or a dry-run `origin`, make-verify makes no `gh` call and prints #10 instead of opening a PR.
- AC-19.4 With a GitHub host and a yes, make-verify pushes and opens the PR through `gh api` REST, never `gh pr`.
- AC-19.5 Service-only and both-surface apps stop with #6 and generate nothing.
- AC-19.6 An existing skill without `refresh` stops with #5; with `refresh` steps 4 to 6 rerun and every feature file is driven.
- AC-19.7 A generated skill has the four header lines, the seven H2s and the feature map exactly as C3 and C4 say, and passes `check-verify-skill.py`.
- AC-19.8 `check-verify-skill.py` behaves as C6: each check's problem text, exit codes 0, 1 and 2, and `check-verify-skill: ok`.
- AC-19.9 `redact-evidence.py` behaves as C7: each pattern is redacted, an 8-character env value is redacted, a 4-character one is not, `summary.md` is scanned, PNGs are not, and `--check-only` exits 1 on a match without printing the value.
- AC-19.10 Environment-not-set-up and broken-base cases stop with #7 and #8 and generate nothing.
- AC-19.11 The proof run saves C5 evidence files, redacts, cleans up, leaves the evidence in place, and leaves no process running.
- AC-19.12 `.verify-evidence/` is in `.gitignore` and nothing in it is committed.
- AC-19.13 With `evidence: pr-commit` in the profile, make-verify prints #18 and behaves as `local`.
- AC-19.14 The sample app serves the C9 routes, and `POST /login` with the seed user sets `sid`.
- AC-19.15 Every make-verify message a person reads matches wording rows #1, #2, #5 to #10, #17 and #18 word for word.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Unit (script) | Checker and redaction | `scripts/test_check-verify-skill.sh`, `scripts/test_redact-evidence.sh` |
| Fixture | Sample app routes | `scripts/test_sample-web.sh` |
| Skill dry run | make-verify end to end on the sample app | one agent dry run (T5) |

Tests use the repo's `check` helper style (see `scripts/test_profile-hooks.sh`). Extend no existing test file.
- T1 → AC-19.1: run the three repo checks.
- T2 → AC-19.7, AC-19.8: `test_check-verify-skill.sh`. One good fixture skill under `tests/fixtures/verify-skills/good/` and one bad fixture per C6 row, each expecting its exact problem text and exit code; plus exit 2 for a missing folder. Allowed: a shell redirect in a code block, `` `<feature-id>-<step>-laptop.png` `` and `<button>` in inline code. Rejected: `<port>` in prose, `TODO`.
- T3 → AC-19.9: `test_redact-evidence.sh`. Input files hold a header, a nested `accessToken`, a `?token=` URL, a JWT, a bearer token, an 8-character env value and a 4-character env value that must stay. Check the output text, a PNG left byte-identical, `--check-only` on an unredacted file exits 1 with the pattern name and no value printed, and on a redacted file exits 0, and exit 2 for a missing folder.
- T4 → AC-19.14: `test_sample-web.sh` starts the sample app on a free port and checks `/health`, `/`, `/login`, a bad login (401, text), a good login (303, `sid`), and `POST /basket/add` with and without `sid`.
- T5 → AC-19.2 to AC-19.7, AC-19.10 to AC-19.13, AC-19.15: dry run. A fresh subagent copies `tests/fixtures/sample-web/` into a `mktemp -d` git repo whose `origin` is a local bare repo, uses no profile (`board: none`, so nothing reaches the Glue board), and runs make-verify with the question-tool answers and a "yes" to the push written into the prompt. Expect: checker `ok`; `.verify-evidence/` holds the C5 files and `port`; the bare repo has branch `chore/verify-sample-web` with the skill and `.gitignore` and no evidence; `.git/make-verify-pr.md` matches C8; `lsof -i :<port>` is empty. A second run on the same repo prints #5. A third run on a copy with the start command broken prints #8 and generates nothing. A fourth run with a profile of `code.git: gitlab` and no dry-run `origin` prints #10 and makes no `gh` call.

## Files likely to change
New: `core/skills/make-verify/SKILL.md`, `core/skills/make-verify/scripts/check-verify-skill.py`, `core/skills/make-verify/scripts/redact-evidence.py`, `core/skills/make-verify/references/`, `tests/fixtures/sample-web/`, `tests/fixtures/verify-skills/`, `scripts/test_check-verify-skill.sh`, `scripts/test_redact-evidence.sh`, `scripts/test_sample-web.sh`.
Changed: `README.md` (skill list and count), `CHANGELOG.md`, `core/.claude-plugin/plugin.json` (0.4.0), `specs/make-verify/README.md`.

## Non-functional requirements
- Both scripts run on Python 3.9 or later with the standard library only, make no network calls, and finish in under 2 seconds on a skill folder or evidence folder of up to 100 files.
- Redaction never prints a secret value to the terminal or to a file other than the redacted file.

## Decisions
- Laptop path first; evidence commits wait for the cloud spike (you, 2026-12-09).
- `Surface:` is a fourth required header line, so the checker can verify the Drive and Evidence structure (agent recommendation, from round 3).
- A host that is not GitHub gets the GitLab behaviour (agent recommendation, not yet confirmed).
- Wording rows #1, #2, #5 to #10, #17, #18 chosen by tier rules (decided for you).

## Your actions
- [ ] Approve the spec, or say what to change (blocks build)
- [ ] Say if "any host that isn't GitHub gets the GitLab behaviour" is wrong (blocks nothing; changes C2)
