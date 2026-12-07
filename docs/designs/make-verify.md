# make-verify: a verify skill for each repo

Status: draft (review-doc round 1 applied)
Date: 2026-12-07
Source: pstack `create-verification-skill` and `maintain-verification-skill` (MIT, Lauren Tan), cloned 2026-12-07; [external skill-pack comparison](../reviews/2026-12-07-external-skill-packs.md). Cloud-session facts checked against code.claude.com/docs (cloud environments) on 2026-12-07.

## 1. Problem and goal
build-from-spec's **Verify for real** step (section 3 of its skill file) says "open it in a browser" or "run it locally" but not how. Every build works out from scratch how to start the app, sign in, reach the screen and capture proof. The result changes from build to build, steps get skipped, and in a cloud session the proof is lost when the sandbox ends.

Yousuf mostly works from his phone, steering **Claude Code cloud sessions**, and sometimes at the laptop. So verification must run headless in a cloud sandbox, the same steps must work on the laptop, and the proof must be readable on a phone, in the PR.

**Goal:** a new core skill, `make-verify`, that reads a repo once and writes that repo's own **verify skill**: how to launch, health-check, drive and tear down the app, what counts as proof, and a **feature map**. build-from-spec's Verify for real step then uses the verify skill instead of improvising.

**Non-goals (this design):**
- Repos not on GitHub, including work repos on GitLab. Cloud sessions only work with GitHub repos. A later design can add GitLab (evidence through its upload API, at the laptop).
- An upkeep skill like pstack's `maintain-verification-skill`. build-from-spec keeps the map current in the meantime.
- Other skills using the verify skill. design-sync's Build check also captures screens; sharing one capture between the two is a later change.
- orchestrate-build reading a verify skill's `Parallel runs:` line to keep clashing builds in separate waves (later change).
- CLI/TUI, iOS, Android and desktop apps (iOS and desktop can't run in a cloud sandbox).
- Running from the Claude app chat, which has no shell. make-verify says it needs Claude Code (local or cloud) and stops.

## 2. Glossary terms used
New in [GLOSSARY.md](../../GLOSSARY.md): **verify skill**, **feature map**, **doctor**, **evidence commit**. Existing: spec, AC, no cheap green, `Noticed, not touching`, Review notes.

## 3. Design

### 3.1 make-verify (the generator)
Input: a GitHub repo checkout, in Claude Code (local or cloud). Output: a PR in that repo adding `.claude/skills/verify-<app>/`. `<app>` is the repo's directory name in kebab case; in a repo with several apps, the app's folder name in kebab case.

1. **Check the host and existing skill.** If `origin` isn't on github.com, say "GitHub repos only in v1" and stop. If `.claude/skills/verify-*/` already exists for this app, say "A verify skill exists; build-from-spec keeps it current" and stop.
2. **Read the repo, not the user.** From package scripts, Makefile, README, docker-compose, existing Playwright or test setup, routes and seed files, work out:
   - **Surface:** web UI, service/API, or both (both go in one verify skill). Anything else: say it's out of scope for v1, list what was found, stop.
   - **Covers:** the paths this app owns (globs), for matching specs to it.
   - **Run:** the documented dev command, port, env var names, seed data, dependencies.
   - **Drive:** existing harnesses first (Playwright specs, an HTTP client); otherwise headless Playwright for web and `curl` for services.
   - **Parallel runs:** whether two instances can run side by side (port, data dir, database).
   Ask the user only what the repo can't show, in one round, with the question tool.
3. **Report a broken base and stop.** If the app doesn't start as checked out, report the exact command and error, and generate nothing. make-verify never edits app code.
4. **Write the verify skill** (3.2), with real commands and selectors from this repo.
5. **Seed the feature map** with the top 3–5 user-facing features (3.3).
6. **Prove it.** Follow the verify skill's own steps once, end to end, in a fresh shell: launch, doctor, drive one mapped feature, save evidence, clean up. Confirm the evidence still exists after cleanup. Run cleanup after every failed attempt too. A verify skill that never ran is a draft, not a deliverable. Then run `scripts/check-verify-skill.py` (copied into the skill as a helper is not needed: make-verify runs Glue's copy).
7. **Land it.** On branch `chore/verify-skill`: commit `.claude/skills/verify-<app>/`, then make the evidence commit pair (3.4). Ask once before pushing; on yes, push and open the PR with the evidence embedded. Nothing reaches the remote before that yes.

### 3.2 The verify skill (what make-verify writes)
`.claude/skills/verify-<app>/SKILL.md`. Frontmatter: `name: verify-<app>`, and a description naming the app, its surfaces and "use to launch, drive and prove behaviour", so Claude Code's built-in `run` skill also finds it. Below the H1, two required lines:
- `Covers: <glob>, <glob>`
- `Parallel runs: yes` or `Parallel runs: no (<reason>)`

Then these H2 sections, with these exact headings:
- `## Launch` (required): exact command, the ready signal (usable, not just a process answering), and teardown. Starts from an empty data dir, including migrations and seed data. Dependencies run in the sandbox: the preinstalled Postgres 16 or Redis 7 (`service postgresql start`) where the repo allows it, otherwise a container, otherwise the repo's own mocks for third-party APIs.
- `## Cloud setup` (required): the env var **names** the app needs (never values); the setup-script lines for the Claude Code cloud environment (for example `npm ci`, `docker compose pull`); and a one-time checklist of what to add there. Sign-in uses test accounts from the repo's seed or fixture files only.
- `## Doctor` (required): one read-only check that the instance is worth driving: process up, expected port owned by this run, right build, seed account can sign in, and (web) the headless browser starts.
- `## Drive` (required): the recipe with real handles: ARIA roles and accessible names first, then data attributes, never coordinates. Web: headless Playwright launched with `executablePath` set to `$CHROME_PATH` when that variable exists (cloud sandboxes ship Chrome for Testing there and block Playwright's browser download), otherwise Playwright's own browser. Services: exact `curl` calls. A skill with both surfaces has `### Web` and `### Service` under Drive and under Evidence.
- `## Evidence` (required): the proof standards and file names (below), and the redaction rule.
- `## Cleanup` (required): stop what this run started (never kill by process name) and remove scratch state. Never delete evidence.
- `## Helpers` (required only when the skill folder holds scripts): each script is executable and its exact invocation is shown.

**Proof standards.** Use the real user path, not internal setters or test-only endpoints. Capture the action and the resulting state. Check side effects (rows written, responses returned) as well as the screen.

**Evidence files**, all in `.verify-evidence/` at the repo root:
- Web: `<feature-id>-<step>-laptop.png` (1280×800), `<feature-id>-<step>-phone.png` (390×844), `<feature-id>-<step>-aria.txt`
- Service: `<feature-id>-<step>.txt` (request, response status and body)

**Redaction.** Before writing any text evidence, strip `Authorization`, `Cookie` and `Set-Cookie` headers, JSON keys matching `token`, `secret` or `password`, and the values of every env var listed in Cloud setup. Screenshots show seed data only, never a real account. Evidence stays in the PR's history for good, so anything not redacted is published for good.

The verify skill never uses the Claude desktop browser pane or simulator tools, so the same steps work on the laptop and in a cloud session. On the laptop, a person may also watch a run in the browser pane, but no step depends on it.

### 3.3 Feature map
`.claude/skills/verify-<app>/features/README.md` (index of every feature file, baseline preconditions, driving conventions, proof rules) plus one file per feature, `<feature-id>.md`. Each feature file has an H1, one paragraph on the user-visible behaviour, then exactly four H2s, in order: `## Sub-features` (short IDs), `## How to get to it (user POV)`, `## Driving it` (preconditions, then user action → exact command → observable result), `## Gotchas`.

A journey is never weakened to make it pass. If seed data lacks a precondition, the journey is reported `blocked: seed lacks <x>`. That is never a pass and never a code failure, and the reason goes in the feature's Gotchas.

### 3.4 Evidence commits
Evidence goes on the PR's own branch and never reaches main:
1. Commit `.verify-evidence/` alone, as `Verify evidence: <spec or chore>`. This is the **evidence commit**; note its SHA.
2. Commit its removal straight away (`git rm -r .verify-evidence`), so the branch tip never holds evidence.
3. The PR body embeds images pinned to the evidence commit: `![<feature-id> <step> laptop](https://github.com/<owner>/<repo>/blob/<sha>/.verify-evidence/<file>?raw=true)`. Text evidence (ARIA snapshots, service calls) is pasted into the PR body.
4. **PRs with an evidence commit are squash-merged**, so main's history never holds the images and clones stay small. GitHub keeps every PR's commits (`refs/pull/<n>/head`), so the links keep working after merge and after the branch is deleted.

No step pushes on its own: the pair goes up with the push the user already approves (build-from-spec close-out, or make-verify step 7). If that push is refused, nothing is lost that the PR needed, because the build stops before the PR anyway; the report carries the text evidence.

**To check in slice 1:** that SHA-pinned `?raw=true` images render in the GitHub mobile app for a private repo (`playground-app`). If they don't, the PR keeps text evidence inline and lists the images as links to tap, and that decision is recorded in the spec's Findings.

### 3.5 Changes to build-from-spec's Verify for real step
- **Find the skill:** read `Covers:` in each `.claude/skills/verify-*/SKILL.md`. Use every skill whose globs match a file in the spec's "Files likely to change" (a frontend-plus-API change uses both).
- **None found:** use today's Verify for real steps and add one line to the PR's `Noticed, not touching` list: `No verify skill: run make-verify`. Never block.
- **Found:** launch and doctor with the verify skill, then walk **every** UI or service AC scenario using its drive recipe, at laptop and phone widths for UI, as today. Also re-drive the feature files whose sub-features the change touches. Save evidence, clean up, and make the evidence commit pair (3.4).
- **Failure handling:** doctor, relaunch, then retry once. If it still fails, sort by cause:
  - **App broken by this change:** a failing check. Fix the code.
  - **Recipe out of date:** the fix may change only handles or commands (a selector, a route) and only when the spec's own change explains it. Changing an observable result or removing a step is a cheap-green change: stop and propose it (on every route; an unattended builder returns `BLOCKED`). Put the recipe diff in Review notes.
  - **Environment missing** (env var, service, seed data): use today's Verify for real steps for what can't run, and write `Verify not run: <reason>` (or `blocked: seed lacks <x>`) in Evidence.
- **Map upkeep:** when the spec adds a user journey, add its feature file in the same PR, proven by that step's drive. When it changes one, update the file under the recipe rule above.
- **Close-out:** the PR body's Evidence section embeds the evidence commit's files. A PR with an evidence commit says `Merge: squash` above its Summary, and whoever merges (the user, or orchestrate-build's build manager) squash-merges it.

### 3.6 Failure handling (make-verify)
| Case | Behaviour |
|---|---|
| `origin` not on github.com | Say "GitHub repos only in v1"; stop |
| Verify skill already exists for the app | Say build-from-spec keeps it current; stop |
| Surface not web or service | Say "out of scope for v1", list what was found, stop |
| App doesn't start as checked out | Report the exact command and error; generate nothing |
| No seed or fixture account for a signed-in journey | Pick a proof journey that doesn't need sign-in; mark the others `blocked: seed lacks <x>` in their Gotchas and in the PR |
| Env var needed and missing in the sandbox | Put it in Cloud setup; prove a journey that doesn't need it, or stop and show the checklist |
| Port already in use | Pick a free port if the app accepts one; otherwise stop and say which process holds it (never kill it) |
| Headless browser won't start | Doctor reports it with the command and error; stop before the proof run |
| Push refused at step 7 | Retry once, then stop and report; the text evidence goes in the report |

## 4. Modules affected
- New: `core/skills/make-verify/SKILL.md`, and `core/skills/make-verify/references/` holding pstack's MIT `LICENSE` and an adapted feature-map example, credited in the skill
- [core/skills/build-from-spec/SKILL.md](../../core/skills/build-from-spec/SKILL.md): section 3 (Verify for real) and section 5 (Evidence, `Merge: squash`)
- [core/skills/orchestrate-build/SKILL.md](../../core/skills/orchestrate-build/SKILL.md): its merge step squash-merges PRs marked `Merge: squash`
- [GLOSSARY.md](../../GLOSSARY.md); [README.md](../../README.md) skill list and count; `CHANGELOG.md`; `core/.claude-plugin/plugin.json`
- New: `tests/fixtures/sample-web/` (a tiny web page and JSON API, no company content); new `scripts/check-verify-skill.py` and `scripts/test_check-verify-skill.sh`

### Reused from the code
- **`scripts/check-frontmatter.py`:** check-verify-skill.py imports its frontmatter checks instead of repeating them, and copies its output contract.
- **`Noticed, not touching`** list and Note event (spec 018) for the "no verify skill" suggestion. No new Glue event.
- **No cheap green** (build-from-spec section 1, spec 018) governs recipe fixes. No new rule.
- **Review notes** (build-from-spec section 5) for recipe diffs.
- **build-from-spec's existing Verify for real steps** stay as the fallback, unchanged.
- **Claude Code's built-in `run` skill** already looks for a project skill that launches the app; the verify skill's description is written so `run` finds it.
- **design-sync's Build check** already commits screenshots in build PRs. Evidence commits differ on purpose: they are removed before merge, so they never reach main.
- **New mechanisms and why:** the evidence commit pair (cloud sandboxes are wiped and `gh` can't attach images to a PR body); the structural checker (the generator's output is agent-written text, so a script is the only repeatable test of its shape).

## 5. Success criteria
- On the sample app, make-verify produces a verify skill that passes `check-verify-skill.py`, and its proof run leaves an evidence commit pair whose images render in a PR.
- In `playground-app` (private), SHA-pinned evidence images render in the GitHub mobile app, or the text-and-links fallback is recorded.
- On `playground-app`, in a cloud session started from the phone, make-verify lands a verify skill PR, and the next build-from-spec run uses it, with evidence visible in the PR on the phone.
- A build in a repo with no verify skill behaves as today, plus one Noticed line.

## 6. Testing approach
- **Seam 1: `scripts/check-verify-skill.py <skill dir>`.** Checks, each reported as `file:line: problem`, then `check-verify-skill: ok`; exit 0 clean, 1 problems, 2 couldn't read the folder:
  - frontmatter, through check-frontmatter.py's functions, with `name` equal to the folder name
  - the `Covers:` and `Parallel runs:` lines
  - the required H2s in 3.2, exactly as written; `## Helpers` when the folder holds scripts; `### Web` and `### Service` when both surfaces are present
  - every helper script executable
  - every feature file has exactly the four H2s in order, and the index lists every feature file and no missing one
  - no placeholders: `<[a-z][a-z-]*>` outside fenced code blocks, and the whole words `TODO` or `TBD` anywhere
  Unit-tested by `scripts/test_check-verify-skill.sh` with one good fixture skill and one bad fixture per rule, including allowed lines (a shell redirect in a code block, `<feature-id>` inside a code block) and rejected lines.
- **Seam 2: make-verify behaviour.** A dry run: a fresh subagent copies `tests/fixtures/sample-web/` into a `mktemp -d` git repo whose `origin` is a local bare repo, then runs make-verify there with "yes" given to the push. Expect a checker pass, an evidence commit followed by its removal on `chore/verify-skill` in the bare repo, and nothing left running (`lsof -i :<port>` empty). Nothing is pushed to glue-harness.
- **Seam 3: build-from-spec integration.** Dry runs in the same throwaway repo: (a) with a verify skill, every AC scenario walked and the evidence commit pair present; (b) with none, today's steps plus the Noticed line; (c) with a selector the spec renamed, the recipe fixed and its diff in Review notes; (d) with an observable result that no longer matches, the builder stops instead of editing the recipe.
- **Mobile rendering check (slice 1, one-off).** On `playground-app`, open a throwaway PR with one evidence commit pair. Yousuf opens it in the GitHub mobile app and says whether the images render. The answer goes in slice 1's spec Findings, then the PR is closed.
- No tests of wording or layout.

## 7. Rollout and rollback
- Ships in glue-core minor releases, one slice at a time. The Verify for real change is safe without any verify skill, because the fallback is today's behaviour.
- Rollback: revert the Verify for real change. Generated verify skills stay harmless (they're plain skills). Evidence lives only in PR history, so there is nothing to delete.

## 8. Proposed slicing
1. **make-verify for web UI**, the sample app (web page), `check-verify-skill.py` and its tests, the evidence commit pair, and the mobile rendering check. Depends on: none.
2. **Service/API surface** in make-verify and the sample app's API. Depends on: 1.
3. **build-from-spec Verify for real integration**, plus orchestrate-build's squash merge. Depends on: 1 (and 2 for the service dry runs).
4. **Acceptance run** on `playground-app` in a cloud session from the phone. A run, not a spec; findings feed `retro`. Depends on: 1–3.

## 9. Open questions
None. The mobile rendering answer is gathered in slice 1, and both outcomes are defined in 3.4.
