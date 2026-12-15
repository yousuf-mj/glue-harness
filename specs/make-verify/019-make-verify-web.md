# 019 · make-verify: verify skills for web UI apps, at the laptop

Status: done
Route: feature
Estimate: 4 h agent time, approval to merged PR (estimate)
Measured: 15 min, first to last build commit · 18 ACs · real run yes · PR #71
Depends on: none
Ships in: glue-core, next minor release (version set at release)
Design: [docs/designs/make-verify.md](../../docs/designs/make-verify.md) (sections 3.1 to 3.3, 3.7); wording: [docs/designs/make-verify-wording.md](../../docs/designs/make-verify-wording.md)
Design impact: none. The design already describes this slice and was updated on 2026-12-09 (profile settings, laptop-first slicing, lock text).

## Summary
- After this slice, `make-verify` reads a web app's repo once and writes that repo's own verify skill: how to launch it, check it is healthy, drive it, and what counts as proof.
- It works at the laptop, on GitHub and other hosts, and keeps evidence on the laptop.
- Three scripts make the result testable and safe to show: a structure checker, a redaction script and an `origin` parser.
- Nothing uses the verify skill yet (slice 021). Services and cloud evidence come later (020, 022).
- Status: Signed off 2026-12-09 (by you).

## Scope
A new skill, `make-verify`, that writes `.claude/skills/verify-<app>/` for a web UI app and lands it as a branch, plus the checker, the redaction script, the `origin` parser, a sample web app for tests, and the profile `## Git` and `## Verify` reading.

## Out of scope
- Service/API apps (020). Service-only and both-surface apps stop with wording #6 until then.
- build-from-spec using the verify skill, the lock, `--match` (021).
- Evidence commits, squash settings, cloud runs and the cloud proxy's `origin` shape (022). With `evidence: pr-commit`, make-verify behaves as `local` and prints wording #18.
- Opening GitLab merge requests; GitHub Enterprise (treated as not GitHub); an upkeep skill; CLI, iOS, desktop apps.

## Behaviour
Terms: **verify skill**, **feature map**, **doctor** as in `GLOSSARY.md`. "Profile" means the loaded profile skill. Messages quote the wording table by row number; their texts live in `core/skills/make-verify/references/wording.md` (C11).

**Scenario 1: host and settings (step 1).**
- make-verify reads `git config --get remote.origin.url` (the raw URL, before any `insteadOf` rewrite) and runs `parse-origin.py` on it (C10). The host in `origin` always decides. If the profile's `code.git` names a different host, it prints #2 once.
- Given the host is `github.com`, Then it runs `gh api repos/<owner>/<repo>`, reads `default_branch` from the answer, and if the call fails prints #1 and stops.
- Given any other host, Then it makes no `gh` call and goes to step 2.
- Given `origin` is a local path or a `file://` URL (a dry run), Then owner and repo are `test/test`, no host call is made, the default branch is `main`, and step 9 follows the non-GitHub behaviour.
- Given the profile has no `## Git` section, Then the profile is ignored and the host comes from `origin` alone.

**Scenario 2: pick one app (step 2).** Given several folders each have a `package.json` with a `dev` or `start` script (or the root `package.json` lists `workspaces`), When make-verify starts, Then it asks #22 and, on no choice, #23, and generates nothing until one is chosen. `<app>` is: for a single-app repo, the root `package.json` `name` without any `@scope/` (or the repo folder's name if there is none); for a multi-app repo, the chosen folder's name. Always in kebab case.

**Scenario 3: existing skill (step 3).** Given `.claude/skills/verify-<app>/` exists and the call has no `refresh`, Then make-verify prints #5 and stops. With `refresh`, it runs steps 4 to 6 again to rewrite every section of `SKILL.md`, keeps the feature files, drives every feature file in step 8 (a failing feature is fixed if the cause is a stale selector or command, otherwise reported), then continues at step 9 on branch `chore/verify-<app>-refresh`.

**Scenario 4: read the repo (step 4).** make-verify reads package scripts, Makefile, README, docker-compose, existing Playwright or test setup, routes and seed files. It decides: surface (`web`; anything else prints #6 and stops), the `Covers` globs, the run command, port, env var names, seed data, dependencies, how to drive, and whether two instances can run side by side. It asks the user only what the repo can't show, in one round.

**Scenario 5: try to start it (step 5).**
- Given a missing env var, stopped dependency or unrun setup step, Then it prints #7 with the Cloud setup checklist and stops. Nothing is generated.
- Given the code fails to build or start, Then it prints #8 and stops. It never edits app code.
- Given the port is in use, Then it uses a free port if the app accepts one, otherwise prints #24 and stops.

**Scenario 6: write the skill and the map (steps 6 and 7).** It writes the verify skill (C3) with real commands and selectors, copies `scripts/redact-evidence.py` from the make-verify skill folder into the new skill's `scripts/` (executable), writes `scripts/package.json` (C3), and seeds the feature map with the 3 to 5 most user-facing features (C4).

**Scenario 7: prove it (step 8).** In a fresh shell it follows the new skill's own steps once: launch (which clears `.verify-evidence/` first), doctor, drive one mapped feature at 1280×800 and 390×844, save evidence and the `port` file to `.verify-evidence/`, redact, clean up. It confirms the evidence files still exist after cleanup, and also runs Cleanup after any failed attempt. If the headless browser won't start it prints #25 and stops; if redaction exits 1 it prints #26 and stops. It writes `Proven in: laptop (cloud setup unproven)`, then runs `check-verify-skill.py` on the new folder; if that still fails after one fix attempt, it prints #27 and commits nothing.

**Scenario 8: land it (step 9).**
- It creates branch `chore/verify-<app>` (or `-refresh`), adds `.verify-evidence/` to `.gitignore`, commits the skill and `.gitignore`, and writes `.git/make-verify-pr.md` (C8).
- It asks #9 on a GitHub host, or #20 on any other host or in a dry run. On a yes it pushes (one retry; if still refused it prints #28 and stops). Nothing reaches the remote before a yes.
- On a no, nothing is pushed: the commit and the PR text stay local, and it prints #19.
- After a yes on a GitHub host (not a dry run) it opens the PR with `gh api -X POST repos/<owner>/<repo>/pulls -f title="$(head -n 1 .git/make-verify-pr.md)" -f head=chore/verify-<app> -f base=<default_branch> -F body="$(tail -n +3 .git/make-verify-pr.md)"`.
- After a yes on any other host, or in a dry run, it opens nothing and prints #10.
- If the profile's `evidence` is `pr-commit`, it prints #18 once, in the final report, and carries on as `local`.

## Contracts
**C1 make-verify skill:** `core/skills/make-verify/SKILL.md`. Frontmatter: `name: make-verify`, and a one-line `description` (no `<`, `>`, or `: `) that says to use it only when asked to make or refresh a verify skill. Calls: `make-verify` and `make-verify refresh`. In a chat with no shell (the Claude app), it prints #21 and stops. Shipped files: `scripts/check-verify-skill.py`, `scripts/redact-evidence.py`, `scripts/parse-origin.py`, `references/`: `LICENSE-pstack` (the MIT licence text copied verbatim from the `cursor/plugins` repository's pstack plugin, by Lauren Tan, as used for `docs/reviews/2026-12-07-external-skill-packs.md`; if it can't be fetched, stop and ask), `CREDITS.md` (one line: `Adapted from pstack create-verification-skill (MIT, Lauren Tan, cursor/plugins).`), `feature-map-example.md` (the sample app's `basket` feature file in the C4 shape, up to 40 lines) and `wording.md`.

**C2 profile reading.** From the loaded profile: `## Git` keys `glue.git` and `code.git` (`github` or `gitlab`); `## Verify` keys `where` and `evidence`. A missing section or key means `where: laptop`, `evidence: local`. The host never comes from the profile (see C10).

**C3 verify skill** at `.claude/skills/verify-<app>/`:
- `SKILL.md` frontmatter: `name: verify-<app>`; `description` naming the app, its surface and "use to launch, drive and prove behaviour".
- Below the H1, these four lines, in this order: `Surface: web`; `Covers: <glob>, <glob>` (repo-relative globs, matched with Python `fnmatch.fnmatchcase`, so `*` crosses folders, including the paths of workspace packages the app depends on); `Parallel runs: yes` or `Parallel runs: no (<reason>)`; `Proven in: laptop (cloud setup unproven)`.
- These H2s in this order: `## Launch`, `## Cloud setup`, `## Doctor`, `## Drive`, `## Evidence`, `## Cleanup`, `## Helpers`.
  - Launch: clear `.verify-evidence/` first; run `npm install --prefix scripts` and set `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1`; the command, the ready signal (the page's heading or a health route answers, not just an open port), and the teardown; start from an empty data dir; with `Parallel runs: yes`, a free port and its own database name each run.
  - Cloud setup: env var names as bullets ``- `NAME`: what it is`` (never values), setup-script lines, a one-time checklist. Test accounts only from the repo's seed or fixture files.
  - Doctor: one read-only check: process up, expected port owned by this run, the served page shows the build's expected heading, seed account can sign in, headless browser starts.
  - Drive: handles in order: ARIA role and accessible name, then data attribute, never coordinates. Headless Playwright with `executablePath` from, in order: `$CHROME_PATH`; `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`; `google-chrome` or `chromium` on `PATH`. If none exists the Doctor prints #25.
  - Evidence: proof standards (real user path, action and resulting state, side effects checked), the file names in C5, the redaction command `scripts/redact-evidence.py --skill-dir .claude/skills/verify-<app> .verify-evidence`.
  - Cleanup: stop what this run started (never by process name), remove scratch state, never delete evidence.
  - Helpers: each script, executable, with its exact invocation.
- `scripts/redact-evidence.py` (executable) and `scripts/package.json` listing `playwright-core` at one exact version (no range): the newest 1.x release on npm when make-verify runs.

**C4 feature map:** `features/README.md` lists every feature file as one bullet `- [<feature-id>](<feature-id>.md): <one line>` plus baseline preconditions, driving conventions and proof rules. Each `features/<feature-id>.md` has an H1, one paragraph of user-visible behaviour, then exactly these H2s in order: `## Sub-features`, `## How to get to it (user POV)`, `## Driving it`, `## Gotchas`. `<feature-id>` matches `[a-z0-9]+(-[a-z0-9]+)*`. A journey whose seed data lacks a precondition is reported `blocked: seed lacks <x>` (wording #17) in its Gotchas, never as a pass.

**C5 evidence** in `.verify-evidence/` at the repo root (git-ignored): `<feature-id>-<step>-laptop.png` (1280×800), `<feature-id>-<step>-phone.png` (390×844), `<feature-id>-<step>-aria.txt`, `port` (one line: the port the instance used, written by the proof run and kept after cleanup), and `summary.md`: a Markdown table with header `| feature | step | result | files |`, one row per step, `result` one of `pass`, `fail`, `blocked: <reason>`.

**C6 `check-verify-skill.py [--skip-glob-check] <skill dir>`** (Python 3.9+, standard library only, no network). Prints each problem as `file:line: problem`, then `check-verify-skill: ok` if none. Exit 0 clean, 1 problems, 2 folder unreadable (`check-verify-skill: cannot read <dir>`). Checks and messages:

| Check | Problem text |
|---|---|
| Frontmatter rules copied from `scripts/check-frontmatter.py` (it cannot import it) | as that script |
| `name` equals the folder name | `name does not match folder` |
| The four header lines, in the C3 formats | `missing or malformed line: <Surface\|Covers\|Parallel runs\|Proven in>` |
| Each `Covers:` glob matches at least one file from `git ls-files` (checked only inside a git repo) | `glob matches no tracked file: <glob>` |
| The seven H2s in C3, exact text and order | `missing section: <heading>` |
| `scripts/redact-evidence.py` exists, every file in `scripts/` is executable (except `package.json`) | `script missing or not executable: <file>` |
| Each feature file has the four H2s in order; the index lists every feature file and none missing | `feature file problem: <file>` |
| No `<[a-z][a-z-]*>` outside fenced code blocks and inline code spans; no whole word `TODO` or `TBD` anywhere | `placeholder: <text>` |

The glob row runs against `git ls-files` of the git repo that contains the skill folder (`git -C <dir> rev-parse --show-toplevel`). `--skip-glob-check` skips that row, for fixtures that live inside another repo.

**C7 `redact-evidence.py [--check-only] [--skill-dir DIR] DIR`** (same language rules). Rewrites every file under `DIR` except `*.png` in place, then re-scans. With `--check-only` it rewrites nothing and only scans, so any match exits 1. The replacement is `[redacted]`, and a value that is already `[redacted]` never matches. Rules, with pattern names used in output:
- `header`: the value of `Authorization`, `Cookie`, `Set-Cookie` and `X-Api-Key` lines (name matched ignoring case).
- `json-key`: the string or number value of any JSON key (a number becomes the string `"[redacted]"`, so the JSON stays valid) whose name contains, ignoring case, `token`, `secret`, `password`, `passwd`, `apikey`, `api_key`, `auth`, `session`, `cookie` or `jwt`. Keys named exactly `author` or `authors` (ignoring case) are exempt.
- `url-param`: the value of a URL query parameter whose name contains one of those words.
- `jwt`: `eyJ` followed by two more dot-separated base64url parts. `bearer`: `Bearer <token>`.
- `env-value`: any value of 8 or more characters of an env var named in the skill's `## Cloud setup` bullets (read from `--skill-dir`), taken from the process environment and from `.env*` files in the current folder. A `.env` line is `KEY=VALUE` with an optional leading `export `, optional single or double quotes around the value, and `#` comment lines ignored. Values under 8 characters are left.
- Out of scope: form-encoded request bodies and secrets with no recognisable name.
Output: for any match that survives, `<file>:<line>: <pattern-name>` (never the value) and exit 1. Exit 0 if clean, 2 if `DIR` is unreadable.

**C8 `.git/make-verify-pr.md`:** line 1 is the title, `Verify skill: <app>` (or `Verify skill refresh: <app>`); line 2 blank; then the body from line 3: a `## Summary` of one line, a `## Evidence` table copied from `summary.md` after redaction, and `Screenshots are in .verify-evidence/ on the laptop and are not committed.` The REST call in scenario 8 uses line 1 as the title and lines 3 onward as the body.

**C9 sample app** `tests/fixtures/sample-web/` (no company content, no dependencies): `package.json` (`start` runs `node server.js`), `server.js`, `basket.js` (exports `LABEL`, the string `'Basket'`, and the storage functions; `server.js` builds the status text as `<LABEL>: <n>`), `README.md`. Sessions and tokens live in memory and are valid until the server restarts. Env `PORT` (default 4317), `DATA_DIR` (default `./data`, created if missing, holds `basket.json`). Routes: `GET /health` → 200 `ok`. `GET /` → 200 HTML with `<h1>Sample shop</h1>`, a list of items Tea (`tea`) and Coffee (`coffee`) each with an "Add to basket" button posting to `POST /basket/add` (field `item`), `<p role="status">Basket: <n></p>`, and `Signed in as demo@example.test` when signed in. `GET /login` → form with fields labelled "Email" and "Password" and a button "Sign in". `POST /login` with seed user `demo@example.test` / `demo-pass` → 303 to `/` and cookie `sid`; otherwise 401 with the text "Wrong email or password". `POST /basket/add` without a valid `sid` → 303 to `/login`; with one → adds the item and 303 to `/`; an item that isn't `tea` or `coffee` → 422 with the text `Unknown item`.

**C10 `parse-origin.py <url>`** (same language rules; the caller passes the output of `git config --get remote.origin.url`). Prints one line and exits 0: `<host> <owner> <repo>` for a URL; or `dryrun` for a local path or a `file://` URL. Owner and repo are the last two path parts after removing a trailing `.git`. The host is the part between `://` and the next `/`, dropping any `user@` and `:port`; for the scp form `user@host:owner/repo.git` it is the part between `@` and `:`. The caller treats host `github.com` as GitHub and every other host as not GitHub. Exit 2 with `parse-origin: cannot read <url>` if there are fewer than two path parts.

**C11 `references/wording.md`:** one section per wording row used by make-verify (#1, #2, #5 to #10, #17 to #28, and #30 added by 020), `## #<n>` then the chosen text exactly as in the wording table. Placeholders such as `<supported surfaces>` stay in the text and are filled by the skill (`web` in this spec). SKILL.md refers to rows by number and reads their text from this file.

## Error and edge cases
| Case | Result |
|---|---|
| No `gh`, or `gh api` fails on a `github.com` host | #1, stop |
| Surface is service or both | #6 with what was found, stop |
| Two apps, user doesn't choose | #23, generate nothing |
| No seed or fixture account for a signed-in journey | Prove a journey that needs no sign-in; mark the others `blocked: seed lacks <x>` (#17) in their Gotchas and the PR |
| Env var needed by some journeys only | Put it in Cloud setup; prove a journey without it; stop (#7) only if none can run without it |
| Port in use | Free port if the app accepts one, else #24 |
| Headless browser won't start | #25, stop before the proof run |
| Redaction exits 1 | #26, stop before committing |
| Push refused after one retry | #28 |
| `check-verify-skill.py` problems after one fix attempt | #27, commit nothing |
| `parse-origin.py` exits 2 | Treat as a non-GitHub host, no `gh` call, and say so in the final report |

## Acceptance criteria
- AC-19.1 `core/skills/make-verify/SKILL.md` exists with the C1 frontmatter and passes `check-frontmatter.py`, `check-shared.py` and `check-names.sh`.
- AC-19.2 The host comes from `origin` through `parse-origin.py`; a profile that disagrees prints #2 once; a missing `## Git` section is ignored.
- AC-19.3 With a dry-run `origin` or any host that isn't `github.com`, make-verify makes no `gh` call and prints #10 instead of opening a PR.
- AC-19.4 On `github.com`, after a yes, make-verify pushes and opens the PR through `gh api` REST (never `gh pr`), with base equal to the repo's `default_branch`, the title from line 1 and the body from lines 3 onward of `.git/make-verify-pr.md`.
- AC-19.5 Service-only and both-surface apps print #6 and generate nothing.
- AC-19.6 An existing skill without `refresh` prints #5; with `refresh` steps 4 to 6 rerun and every feature file is driven.
- AC-19.7 A generated skill has the four header lines, the seven H2s and the feature map exactly as C3 and C4 say, and passes `check-verify-skill.py`.
- AC-19.8 `check-verify-skill.py` behaves as C6: each check's problem text (including the unmatched `Covers` glob), exit codes 0, 1 and 2, and `check-verify-skill: ok`, and a 100-file skill folder is checked in under 2 seconds.
- AC-19.9 `redact-evidence.py` behaves as C7: each pattern is redacted, `X-Api-Key` is redacted, `author` is not, an 8-character env value is redacted and a 4-character one is not, `.env` quoting and `export` are handled, `summary.md` is scanned, PNGs are not, a redacted file passes `--check-only` (exit 0), `--check-only` on an unredacted file exits 1 without printing the value, and a 100-file folder finishes in under 2 seconds.
- AC-19.10 Environment-not-set-up and broken-base cases print #7 and #8 and generate nothing.
- AC-19.11 The proof run clears `.verify-evidence/` at Launch, saves the C5 files including `port`, redacts, cleans up, leaves the evidence in place, and leaves no process running.
- AC-19.12 `.verify-evidence/` is in `.gitignore` and nothing in it is committed.
- AC-19.13 With `evidence: pr-commit` in the profile, make-verify prints #18 once, in the final report, and behaves as `local`.
- AC-19.14 The sample app serves the C9 routes, and `POST /login` with the seed user sets `sid`.
- AC-19.15 Every text in `references/wording.md` is word for word the chosen text of its row in the wording table, and every number in C11 has a section.
- AC-19.16 `parse-origin.py` returns the right `<host> <owner> <repo>` for an https URL, an https URL with a trailing `.git`, an https URL with `user@` and `:port`, an scp-form ssh URL, and a GitHub Enterprise host; returns `dryrun` for a local path and a `file://` URL; and exits 2 for a URL with fewer than two path parts.
- AC-19.17 On a no to #9 or #20, nothing is pushed, `.git/make-verify-pr.md` still exists, and #19 is printed.
- AC-19.18 #1, #7, #8, #22, #23, #24 and #28 are printed in their stop cases (T6 runs 4, 5, 11, 12, 13, 14). #21, #25, #26 and #27 are checked by reading the skill: each needs a machine or skill state that a dry run can't reliably produce.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Unit (script) | Checker, redaction, origin parser, wording file | `scripts/test_check-verify-skill.sh`, `scripts/test_redact-evidence.sh`, `scripts/test_parse-origin.sh`, `scripts/test_make-verify-wording.sh` |
| Fixture | Sample app routes | `scripts/test_sample-web.sh` |
| Skill dry run | make-verify end to end on the sample app | agent dry runs (T6) |

Tests use the repo's `check` helper style (see `scripts/test_profile-hooks.sh`). Extend no existing test file.
- T1 → AC-19.1: run the three repo checks.
- T2 → AC-19.7, AC-19.8: `test_check-verify-skill.sh`. One good fixture skill under `tests/fixtures/verify-skills/good/` and one bad fixture per C6 row, each expecting its exact problem text and exit code; exit 2 for a missing folder. Allowed: a shell redirect in a code block, `` `<feature-id>-<step>-laptop.png` `` and `<button>` in inline code. Rejected: `<port>` in prose, `TODO`. A parity case runs `check-frontmatter.py` and this checker over the same bad frontmatters and expects the same problem text. A 100-file skill folder finishes in under 2 seconds.
- T3 → AC-19.9: `test_redact-evidence.sh`. Input files hold a header, `X-Api-Key`, a nested `accessToken`, an `author` key, a `?token=` URL, a JWT, a bearer token, 8-character and 4-character env values, and a `.env` file using `export` and quotes. Check the output text, that a numeric value becomes the string `"[redacted]"`, a PNG left byte-identical, `--check-only` exit codes, exit 2 for a missing folder, that stdout and stderr contain none of the secret values, and that a 100-file folder finishes in under 2 seconds.
- T4 → AC-19.14: `test_sample-web.sh` starts the sample app on a free port and checks `/health`, `/`, `/login`, a bad login (401, text), a good login (303, `sid`), and `POST /basket/add` with and without `sid`.
- T5 → AC-19.15, AC-19.16: `test_parse-origin.sh` runs every AC-19.16 case; `test_make-verify-wording.sh` parses the wording table's chosen column and compares each row with its `## #<n>` section in `references/wording.md`.
- T6 → AC-19.2 to AC-19.7, AC-19.10 to AC-19.13, AC-19.17, AC-19.18: dry runs, one fresh subagent each, in a `mktemp -d` git repo named `sample-web` holding a copy of `tests/fixtures/sample-web/` without its `.claude/` folder, with a local bare repo as `origin`, no `## Glue` board (`board: none`, so nothing reaches the Glue board), and the question-tool answers and the "yes" to the push written into the prompt. A stub `gh` on `PATH` records its arguments to a file and answers `gh api repos/<owner>/<repo>` with `{"default_branch":"trunk"}`.
  - Run 1, happy path: checker `ok`; `.verify-evidence/` holds the C5 files and `port`; the bare repo has branch `chore/verify-sample-web` with the skill and `.gitignore` and no evidence; `.git/make-verify-pr.md` matches C8; `lsof -i :<port>` is empty; the stub saw no `gh` call.
  - Run 2: a second run prints #5. Run 3: `refresh` rebuilds and drives every feature.
  - Run 4: start command broken → #8, nothing generated. Run 5: a required env var unset → #7 with the checklist.
  - Run 6: a copy with no web routes → #6.
  - Run 7: `origin` set to `https://github.com/test-owner/sample-web.git` with a git `insteadOf` rewrite to the bare repo: the stub shows `gh api repos/test-owner/sample-web`, then `-X POST …/pulls` with base `trunk`, title from line 1 and body from lines 3 onward, and no `gh pr`.
  - Run 8: `origin` set to a `gitlab.example` URL the same way: no `gh` call, #10, and the profile `code.git: github` produces #2.
  - Run 9: answer "no" to the push: #19, the bare repo is unchanged, `.git/make-verify-pr.md` exists.
  - Run 10: profile `evidence: pr-commit` → #18 in the final report.
  - Run 11: as run 7, but the `gh` stub exits 1 on `gh api repos/…` → #1, stop, nothing pushed.
  - Run 12: a copy with two apps (`apps/a`, `apps/b`) and no choice given → #22, then #23, nothing generated.
  - Run 13: port 4317 held by a stub listener and the app unable to take another port → #24.
  - Run 14: the bare repo has a `pre-receive` hook that exits 1 → the push is retried once, then #28.
  - Profile fixture: unless a run says otherwise, the prompt says `Treat this text as the loaded profile:` followed by `## Git`, `glue.git: github`, `code.git: github`, `## Verify`, `where: laptop`, `evidence: local`.

## Files likely to change
New: `core/skills/make-verify/SKILL.md`, `core/skills/make-verify/scripts/check-verify-skill.py`, `core/skills/make-verify/scripts/redact-evidence.py`, `core/skills/make-verify/scripts/parse-origin.py`, `core/skills/make-verify/references/` (including `wording.md`), `tests/fixtures/sample-web/`, `tests/fixtures/verify-skills/`, `scripts/test_check-verify-skill.sh`, `scripts/test_redact-evidence.sh`, `scripts/test_parse-origin.sh`, `scripts/test_make-verify-wording.sh`, `scripts/test_sample-web.sh`.
Changed: `README.md` (skill list and count), `CHANGELOG.md`, `core/.claude-plugin/plugin.json` (0.4.0), `specs/make-verify/README.md`.

## Docs and guides to update
- `README.md`: add `make-verify` to the skill list and update the skill count.
- `CHANGELOG.md`: one entry for the new skill, its scripts and the sample app.
- `GLOSSARY.md`: none (verify skill, feature map, doctor and evidence commit are already defined).

## Non-functional requirements
- All three scripts run on Python 3.9 or later with the standard library only and make no network calls.
- Redaction never prints a secret value to the terminal or to a file other than the redacted file (tested in T3).
- Screenshots are not redacted; they stay on the laptop and are never committed (022 plans for this before any screenshot is committed).

## Decisions
- Laptop path first; evidence commits wait for the cloud spike (you, 2026-12-09).
- `Surface:` is a fourth required header line, so the checker can verify the Drive and Evidence structure (agent recommendation, from round 3).
- A host that isn't `github.com` gets the non-GitHub behaviour: commit, push after a yes, merge request text in a file, nothing opened (you, 2026-12-09).
- The host always comes from `origin`; the profile only supplies a cross-check (you, 2026-12-09).
- REST is the only PR path, as in the design (design, 2026-12-07); the review's `gh pr create` suggestion was not taken.
- `disable-model-invocation` is not used: it is unproven on claude.ai and an unknown key could break the plugin upload. The description says to use it only when asked (decided for you).
- Wording rows #1, #2, #5 to #10, #17 to #28 chosen by tier rules (decided for you).

## Your actions
Nothing to action. Approved 2026-12-09 (by you), so build-from-spec can build it.
