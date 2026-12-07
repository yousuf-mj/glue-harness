# make-verify: a verify skill for each repo

Status: draft
Date: 2026-12-07
Source: pstack `create-verification-skill` and `maintain-verification-skill` (MIT, Lauren Tan), cloned 2026-12-07; [external skill-pack comparison](../reviews/2026-12-07-external-skill-packs.md)

## 1. Problem and goal
build-from-spec's **Verify for real** step (section 3 of its skill file) says "open it in a browser" or "run it locally" but not how. Every build works out from scratch how to start the app, sign in, reach the screen and capture proof. The result changes from build to build, steps get skipped, and in a cloud session the proof is lost when the sandbox ends.

Yousuf mostly works from his phone, steering **Claude Code cloud sessions**, and sometimes at the laptop. So verification must run headless in a cloud sandbox, the same steps must work on the laptop, and the proof must be readable on a phone, in the PR.

**Goal:** a new core skill, `make-verify`, that reads a repo once and writes that repo's own **verify skill**: how to launch, health-check, drive and tear down the app, what counts as proof, and a **feature map**. build-from-spec's Verify for real step then runs the verify skill instead of improvising.

**Non-goals (this design):**
- An upkeep skill like pstack's `maintain-verification-skill` (later; build-from-spec keeps the map current in the meantime)
- Other skills using the verify skill (design-sync captures, review-design screenshots)
- CLI/TUI, iOS, Android and desktop apps (iOS and desktop can't run in a cloud sandbox)
- Running from the Claude app chat, which has no shell. make-verify says it needs Claude Code (local or cloud) and stops.

## 2. Glossary terms used
New in [GLOSSARY.md](../../GLOSSARY.md): **verify skill**, **feature map**, **doctor**, **evidence branch**. Existing: spec, AC, `Noticed, not touching`, Review notes.

## 3. Design

### 3.1 make-verify (the generator)
Input: a repo checkout, in Claude Code (local or cloud). Output: a PR in that repo adding `.claude/skills/verify-<app>/`.

1. **Read the repo, not the user.** From package scripts, Makefile, README, docker-compose, existing Playwright/test setup, routes and seed files, work out:
   - **Surface:** web UI or service/API (v1). A repo with both gets both in one verify skill. Anything else: say it's out of scope for v1 and stop.
   - **Run:** the documented dev command, port, env var names, seed data, dependencies.
   - **Drive:** existing harnesses first (Playwright specs, an HTTP client); otherwise headless Playwright via `npx playwright` for web, `curl` for services.
   - **Isolate:** whether two instances can run side by side (port, data dir). If not, the skill says so.
   Ask the user only what the repo can't show, in one round, using the question tool.
2. **Fix or report a broken base.** If the app doesn't start as checked out, report the exact error and stop. Don't generate against a broken base.
3. **Write the verify skill** (section 3.2), with real commands and selectors from this repo and no placeholders.
4. **Seed the feature map** with the top 3–5 user-facing features (section 3.3).
5. **Prove it.** Follow the verify skill's own steps once, end to end, in a fresh shell: launch, doctor, drive one mapped feature, capture evidence, push it to the evidence branch, clean up. Confirm the evidence still exists after cleanup. Run cleanup after every failed attempt too. A verify skill that never ran is a draft, not a deliverable.
6. **Land it.** Branch `chore/verify-skill`, commit only `.claude/skills/verify-<app>/`, and ask before pushing and opening the PR. The PR embeds the proof run's evidence.

### 3.2 The verify skill (what make-verify writes)
`.claude/skills/verify-<app>/SKILL.md`, with frontmatter (`name: verify-<app>`; a description naming the app, its surfaces and "use to launch, drive and prove behaviour", so Claude Code's built-in `run` skill also finds it). Sections:
- **Launch:** exact command, the ready signal (usable, not just a process answering), and teardown. Starts from an empty data dir, including migrations and seed data. Dependencies start as **local stand-ins** in the sandbox: a database container, the repo's own mocks for third-party APIs.
- **Cloud setup:** the env var **names** the app needs (never values) and a one-time checklist of what to add to the Claude Code cloud environment. Sign-in uses test accounts from the repo's seed or fixture files only.
- **Doctor:** one read-only check that the instance is worth driving: process up, expected port owned by this run, right build, seed account can sign in.
- **Drive:** the recipe per surface with real handles: ARIA roles and accessible names first, then data attributes, never coordinates. Services: exact `curl` calls.
- **Evidence:** the proof standards. Use the real user path, not internal setters or test-only endpoints. Capture the action and the resulting state. Check side effects (rows written, responses returned) as well as the screen. Web: a screenshot at laptop (1280×800) and phone (390×844) widths per step that matters, plus an ARIA snapshot. Service: request, response body and status. Every artifact is named `<feature-id>-<step>`.
- **Publish evidence:** push artifacts to the evidence branch (section 3.4) and print the Markdown to embed.
- **Cleanup:** stop what this run started (never kill by process name) and remove scratch state. Never delete evidence.
- **Helpers:** any script the skill ships is executable, and its exact invocation is shown in the skill body.

The verify skill never uses the Claude desktop browser pane or simulator tools, so the same steps work on the laptop and in a cloud session. On the laptop, a person may also watch a run in the browser pane, but no step depends on it.

### 3.3 Feature map
`.claude/skills/verify-<app>/features/README.md` (index, baseline preconditions, driving conventions, proof rules) plus one file per feature. Each feature file has an H1, one paragraph on the user-visible behaviour, then exactly four H2s: `Sub-features` (short IDs), `How to get to it (user POV)`, `Driving it` (preconditions, then user action → exact command → observable result), `Gotchas`. If seed data lacks a precondition, the journey reports a failure and the reason goes in `Gotchas`. A journey is never weakened to make it pass.

### 3.4 Evidence branch
- An orphan branch `verify-evidence` in the target repo, created on first use. It never merges to main.
- Each run writes to `<build branch>/<feature-id>-<step>.png` (or `.txt` for service evidence).
- **Rolling window:** each push rebuilds `verify-evidence` as one fresh orphan commit holding only the folders of the last 20 builds (by folder time), then force-pushes it. Older files become unreachable and GitHub removes them, so the repo stays a flat size. Deleting files in a normal commit would not shrink the repo, because git keeps them in history. Screenshots in PRs older than the window show as broken images; their text evidence stays in the PR body.
- The force-push touches only `verify-evidence`, never any other branch.
- The PR body embeds images as `![<feature-id> <step> laptop](https://github.com/<owner>/<repo>/blob/verify-evidence/<path>?raw=true)`. Service evidence is pasted as text, so it needs no hosting.
- **Risk to check in slice 1:** that these images render in the GitHub mobile app for a private repo. If they don't, fall back to committing images on the PR branch under `docs/evidence/<spec>/`, and record that decision.

### 3.5 Changes to build-from-spec's Verify for real step
- **Find the skill:** glob `.claude/skills/verify-*/SKILL.md`. If there are several, use the one whose app holds the spec's files.
- **None found:** use today's Verify for real steps and add one line to the PR's `Noticed, not touching` list: `No verify skill: run make-verify`. Never block.
- **Found:** run the spec's named journeys with the verify skill: launch, doctor, drive, publish evidence, clean up. Embed the evidence in the PR's Evidence section.
- **Failure handling:** doctor, relaunch, then retry once. If it still fails, sort by cause:
  - The app is broken by this change: a failing check. Fix the code.
  - The recipe is out of date (selector, route or step changed): fix the verify skill in this PR and say so in Review notes.
  - The environment is missing something (env var, service): use today's Verify for real steps and write `Verify not run: <reason>` in Evidence.
- **Map upkeep:** when the spec adds or changes a user journey, the build adds or updates that feature file in the same PR, proven by that step's drive.

### 3.6 Failure handling (make-verify)
| Case | Behaviour |
|---|---|
| Surface not web or service | Say "out of scope for v1", list what was found, stop |
| App doesn't start as checked out | Report the exact error and command; generate nothing |
| No seed or fixture account for a signed-in journey | Leave that journey out of the proof run; note it in the feature's `Gotchas` and in the PR |
| Env var needed and missing in the sandbox | Put it in Cloud setup; prove a journey that doesn't need it, or stop with the checklist |
| Port already in use | Pick a free port if the app accepts one; otherwise stop and say which process holds it (never kill it) |
| Evidence push refused | Retry once, then keep the evidence locally, say where, and stop before the PR |

## 4. Modules affected
- New: `core/skills/make-verify/SKILL.md` (and `references/feature-map-example/`, adapted from pstack with credit)
- [core/skills/build-from-spec/SKILL.md](../../core/skills/build-from-spec/SKILL.md): section 3 (Verify for real) and section 5 (the PR's Evidence)
- [GLOSSARY.md](../../GLOSSARY.md); [README.md](../../README.md) skill list and count; `CHANGELOG.md`; `core/.claude-plugin/plugin.json`
- New: `tests/fixtures/sample-web/` (a tiny web page and JSON API, no company content); new `scripts/check-verify-skill.py`

### Reused from the code
- **`Noticed, not touching`** list and Note event (spec 018) for the "no verify skill" suggestion. No new Glue event.
- **Review notes** (build-from-spec section 5) for recipe fixes made during a build.
- **build-from-spec's existing Verify for real steps** stay as the fallback, unchanged.
- **Claude Code's built-in `run` skill** already looks for a project skill that launches the app. The verify skill's description is written so `run` finds it, so no separate launcher is needed.
- **New mechanisms and why:** the evidence branch (cloud sandboxes are wiped and `gh` can't attach images to a PR body; committing to the PR branch would put every screenshot on main); the structural checker (the generator's output is agent-written text, so a script is the only repeatable test of its shape).

## 5. Success criteria
- On the sample app, make-verify produces a verify skill that passes `check-verify-skill.py` and whose proof run leaves evidence on `verify-evidence` that renders in the GitHub mobile app.
- On `playground-app` (private, personal GitHub), in a cloud session started from the phone, make-verify lands a verify skill PR, and the next build-from-spec run uses it, with evidence visible in the PR on the phone.
- A build in a repo with no verify skill behaves as today, plus one Noticed line.

## 6. Testing approach
- **Seam 1: generator output shape.** `scripts/check-verify-skill.py <dir>` checks frontmatter, the required sections in section 3.2, the four H2s in every feature file, the index listing every feature file, executable helpers, and no placeholder text (`<`, `TODO`, `TBD`, `example.com`). Unit-tested with good and bad fixture skills, like the other `scripts/test_*.sh`.
- **Seam 2: generator behaviour.** A dry run: a fresh subagent runs make-verify on `tests/fixtures/sample-web/`. Expect a checker pass, evidence on the evidence branch (and, on a 21st simulated build, the oldest folder gone and one commit on the branch), and nothing left running (`lsof -i :<port>` empty after cleanup).
- **Seam 3: build-from-spec integration.** Dry runs on the sample app: (a) with a verify skill, evidence embedded in the PR body; (b) with none, today's steps plus the Noticed line; (c) with a broken selector, the recipe fixed and noted in Review notes.
- No tests of wording or layout.

## 7. Rollout and rollback
- Ships in glue-core minor releases, one slice at a time. The Verify for real change is safe without any verify skill, because the fallback is today's behaviour.
- Rollback: revert the Verify for real change; any generated verify skills in repos stay harmless (they're plain skills), and `verify-evidence` branches can be deleted.

## 8. Proposed slicing
1. **make-verify for web UI**, the sample app, `check-verify-skill.py`, and the evidence branch with its rolling window, including the mobile rendering check (decides the fallback in section 3.4).
2. **Service/API surface** in make-verify and the sample app's API.
3. **build-from-spec Verify for real integration:** discovery, fallback, failure sorting, evidence in the PR, map upkeep.
4. **Acceptance run** on `playground-app` in a cloud session from the phone. This is a run, not a spec. Findings feed `retro`.

## 9. Open questions
- Do the evidence branch images render in the GitHub mobile app for a private repo? Answered by slice 1's check.
