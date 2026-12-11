---
name: make-verify
description: "Write a repo's own verify skill for a web UI app or an HTTP service or API, covering how to launch it, check it is healthy, drive it and what counts as proof. Use only when asked to make or refresh a verify skill."
---

# Make Verify

Reads one app's repo once (a web UI app, an HTTP service or API, or both) and writes `.claude/skills/verify-[app]/`, then lands it as a branch. Calls: `make-verify` and `make-verify refresh`. Wording texts are in `references/wording.md`; refer to them by row number (`#5`) and print the text there, filling placeholders (`web and service` for the supported surfaces, folder paths for lists, the real command or error for the rest).

Load `me` and the profile skill first. From the profile read `## Git` (`glue.git`, `code.git`) and `## Verify` (`where`, `evidence`). A missing section or key means `where: laptop`, `evidence: local`. The host never comes from the profile.

**No shell** (the Claude app): print #21 and stop.

Scripts live in this skill's own `scripts/` folder (next to this file, not the app's `scripts/`): `parse-origin.py`, `check-verify-skill.py`, `redact-evidence.py` (all Python 3.9+, standard library only), `save-exchange.sh` (bash and `curl`), and `port-owner.sh` (bash, with `lsof` or `ss`). Never edit app code.

## 1. Host and settings
- Run `git config --get remote.origin.url` (the raw URL) and `python3 [this skill's folder]/scripts/parse-origin.py "[url]"`.
- Output `[host] [owner] [repo]`: the host decides. If the profile's `code.git` names a different host, print #2 once (not for `dryrun`, which has no host).
- Host `github.com`: run `gh api repos/[owner]/[repo]` and read `default_branch`. If `gh` is missing or the call fails, print #1 and stop.
- Any other host: make no `gh` call.
- Output `dryrun` (local path or `file://`): owner and repo are `test/test`, no host call, default branch `main`, and step 9 follows the non-GitHub path.
- Exit 2 from the parser: treat as a non-GitHub host, no `gh` call, and say so in the final report.

## 2. Pick one app
If several folders each have a `package.json` with a `dev` or `start` script, or the root `package.json` lists `workspaces`, ask #22 (fill the list with the app folder paths, in backticks). With no choice, print #23 and generate nothing. `[app]` is the root `package.json` `name` without `@scope/` (or the repo folder name) for one app, or the chosen folder's name for several. Always kebab case.

## 3. Existing skill
If `.claude/skills/verify-[app]/` exists and the call has no `refresh`, print #5 and stop. With `refresh` (cut the new branch from the current branch): rerun steps 4 to 6 to rewrite every section of `SKILL.md`, keep the feature files, drive every feature file in step 8 (fix a failing feature if the cause is a stale selector or command, otherwise report it), then continue at step 9 on branch `chore/verify-[app]-refresh`.

## 4. Read the repo
Read package scripts, Makefile, README, docker-compose, any Playwright or test setup, routes and seed files. Decide: surface (`web`, `service` or `web+service`, from routes, an OpenAPI file, handlers, and whether a front end exists), `Covers` globs, run command, port, env var names, seed data, dependencies, how to drive, and whether two instances can run side by side. Ask only what the repo cannot show, in one round.
- Surface is none of `web`, `service` or `web+service` (a CLI, TUI, mobile or desktop app, or a library): print #6 with what you found, and stop.

## 5. Try to start it
- Try-start: run step 4's run command once from the repo root with `nohup` in the background, output to `.verify-scratch/try-start.log` and its pid to `.verify-scratch/pid`. Wait up to 60 seconds for the ready signal (the page heading or a health route answers), then stop that pid and read the log for the cases below.
- Missing env var, stopped dependency or unrun setup step: print #7 with the Cloud setup checklist (env var names with a one-line meaning, setup-script lines, a one-time checklist) and stop. Generate nothing. If the start error names a variable, service or setup step the app needs, that is #7; a failure in the app's own code or command is #8.
- Fails to build or start: print #8 and stop.
- Port in use: use a free port if the app accepts one, otherwise print #24 and stop. Never stop the holder.

## 6. Write the skill
First create branch `chore/verify-[app]` (or `chore/verify-[app]-refresh`) from the current branch, or switch to it if a declined run left it, so nothing is written on the starting branch.

Before any install or `git add`, add `.verify-evidence/` and `.claude/skills/verify-[app]/scripts/node_modules/` to `.gitignore`, so no `git add` can pick up evidence or `node_modules`. Per-run state (the pid and the scratch data dir) goes in a fixed, git-ignored folder such as `.verify-scratch/` (add it to `.gitignore` too), so Cleanup can remove a literal path. Launch starts the server process itself (not through a wrapper like `npm start` that forks), so the saved pid is the one that owns the port, which the Doctor checks.

Use `references/feature-map-example.md` as the shape of a feature file. Write `.claude/skills/verify-[app]/` with real commands and selectors:
- `SKILL.md`: frontmatter `name: verify-[app]`, a `description` naming the app, its surface and "use to launch, drive and prove behaviour" (no angle brackets, no `: `, so quote it). Below the H1, in this order: `Surface: [surface]` (`web`, `service` or `web+service`), `Covers: [glob], [glob]` (repo-relative, matched with `fnmatch.fnmatchcase`, so `*` crosses folders, and include workspace packages the app depends on), `Parallel runs: yes` or `Parallel runs: no ([reason])`, `Proven in: laptop (cloud setup unproven)`.
- H2s in this order: `## Launch`, `## Cloud setup`, `## Doctor`, `## Drive`, `## Evidence`, `## Cleanup`, `## Helpers`.
  - **Launch**: clear `.verify-evidence/` first; for `web` and `web+service` only, `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --prefix .claude/skills/verify-[app]/scripts` (a `service` skill has no Playwright line); the command, the ready signal (the page heading or a health route answers, not just an open port) and the teardown; start from an empty data dir; with `Parallel runs: yes`, a free port each run and, only if the app uses a database, its own database name.
  - **Cloud setup**: env var names as bullets ``- `NAME`: what it is`` (never values), setup-script lines, a one-time checklist. Test accounts only from the repo's seed or fixture files.
  - **Doctor**: one check that changes no app data (signing in or getting a token may create a session; nothing else is written): process up, `.claude/skills/verify-[app]/scripts/port-owner.sh [port] .verify-scratch/pid` exits 0 (exit 1 fails the Doctor), the served page shows the build's expected heading, seed account can sign in (for a service, can obtain a credential, such as a token), headless browser starts (`web` and `web+service` only; a `service` skill needs no browser). A `service` Doctor also checks the build.
  - **Drive**, `service`: plain section of the exact `curl` calls (no `### Web`). For each mapped feature: sign in with a seed account from the repo's seed or fixture files, make the call, check the status code and the body, then check the side effect (for example the row or basket count the call should change) with a second call. Save each step with `.claude/skills/verify-[app]/scripts/save-exchange.sh [feature-id] [step] [METHOD] [URL] --header 'Name: value' --data '[body]'` (the path from the repo root; never raw `curl` for evidence). It prints only the status, so read a value the next call needs (a token) from the saved file; that is why redaction runs only after all driving. Each shell call is fresh: only files on disk carry over, not variables, `cd`, functions or exports. Every block starts at the repo root and reads what it needs from files (the pid from `.verify-scratch/pid`, the port from `.verify-evidence/port`, both written by Launch). A process outlives its shell only when started with `nohup` and its pid saved. `web+service`: `## Drive` holds `### Web` then `### Service`, each as described here.
  - **Drive**, `web`: handles in order: ARIA role and accessible name, then data attribute, never coordinates. Headless Playwright with `executablePath` from `$CHROME_PATH`, then `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`, then `google-chrome` or `chromium` on `PATH`. If none exists, the Doctor prints #25.
  - **Evidence**: proof standards (real user path or call, action and resulting state, side effects checked), the file names below (`web+service` holds `### Web` then `### Service` here too), and `.claude/skills/verify-[app]/scripts/redact-evidence.py --skill-dir .claude/skills/verify-[app] .verify-evidence`.
  - **Cleanup**: stop what this run started (never by process name), remove scratch state, never delete evidence.
  - **Helpers**: each script, executable, with its exact invocation from the repo root (`.claude/skills/verify-[app]/scripts/...`). Every skill lists `scripts/port-owner.sh` with its invocation (`.claude/skills/verify-[app]/scripts/port-owner.sh [port] .verify-scratch/pid`). For `service` and `web+service` it lists `scripts/save-exchange.sh` with its invocation.
- Copy this skill's own `scripts/redact-evidence.py` and `scripts/port-owner.sh` into the new skill's `scripts/` (both executable, for every surface); for `service` and `web+service` also copy `scripts/save-exchange.sh` (executable). For `web` and `web+service` write `scripts/package.json` listing `playwright-core` at one exact version, no range: the newest 1.x on npm now (`npm view playwright-core@1 version`, last line). A `service` skill ships no `scripts/package.json`.
- Evidence files in `.verify-evidence/` at the repo root: for web steps `[feature-id]-[step]-laptop.png` (1280×800), `[feature-id]-[step]-phone.png` (390×844), `[feature-id]-[step]-aria.txt`; for service steps `[feature-id]-[step].txt`, the request and response saved by `save-exchange.sh`; always `port` (one line: the port used, kept after cleanup) and `summary.md`, a table with header `| feature | step | result | files |`, then a `| --- | --- | --- | --- |` row, one row per step (web and API steps alike), result `pass`, `fail` or `blocked: [reason]`.

## 7. Write the feature map
`features/README.md` lists every feature as `- [[feature-id]]([feature-id].md): [one line]`, then baseline preconditions, driving conventions and proof rules. Seed 3 to 5 of the most user-facing features. Each `features/[feature-id].md` has an H1, one paragraph of user-visible behaviour, then exactly these H2s in order: `## Sub-features`, `## How to get to it (user POV)`, `## Driving it`, `## Gotchas`. `[feature-id]` matches `[a-z0-9]+(-[a-z0-9]+)*`. A journey whose seed lacks a precondition goes in its Gotchas as `blocked: seed lacks [x]` (#17), never a pass. No account or credential in seed or fixtures: prove a journey that needs none (for an API, a `GET` that is open) and mark the others blocked. For a service, `Driving it` is the exact `curl` call per step, in the form given in step 6.

## 8. Prove it
In a fresh shell follow the new skill's own steps once: Launch (clears `.verify-evidence/`), Doctor, drive one mapped feature (a web feature at 1280×800 and 390×844; a service feature through `save-exchange.sh`, then a second call for its side effect), save the evidence and `port`, redact, Cleanup. For `web+service` prove one web feature and one service feature, and the Doctor checks both the web sign-in and the API credential. A step whose call returns an unexpected status is `fail` in `summary.md` with the actual status, and the run carries on to Cleanup. If `save-exchange.sh` exits 1 (curl failed, no exchange file is written) the Doctor missed it: add #30 (with what failed) to that feature's Gotchas and mark that step `blocked: curl failed` in `summary.md`. Confirm the evidence files still exist after Cleanup, and run Cleanup after any failed attempt too.
- Headless browser will not start (`web` and `web+service` only): print #25 and stop.
- `redact-evidence.py` exits 1: print #26 and stop.
- Before the checker, confirm the Doctor calls `scripts/port-owner.sh`; if it doesn't, add the call.
- Write `Proven in: laptop (cloud setup unproven)`, then run `python3 [this skill's folder]/scripts/check-verify-skill.py .claude/skills/verify-[app]`. If it still fails after one fix attempt, print #27 and commit nothing.

## 9. Land it
- Stay on the branch from step 6. Check `.gitignore` still holds the three entries from step 6. Commit the skill and `.gitignore`. Never commit evidence.
- Write `.git/make-verify-pr.md`: line 1 `Verify skill: [app]` (or `Verify skill refresh: [app]`), line 2 blank, then `## Summary` (one line), `## Evidence` (the table from `summary.md`, after redaction) and `Evidence is in .verify-evidence/ on the laptop and is not committed.` (`Screenshots are in ...` when the skill has a web surface).
- Ask #9 on a GitHub host, or #20 on any other host or a dry run. Nothing reaches the remote before a yes. On a no, push nothing, keep the commit and the PR text, and print #19.
- On a yes, push. If refused, retry once; if still refused, print #28 and stop.
- GitHub host, not a dry run: open the PR with REST only, never `gh pr`:
  `gh api -X POST repos/[owner]/[repo]/pulls -f title="$(head -n 1 .git/make-verify-pr.md)" -f head=chore/verify-[app] -f base=[default_branch] -F body="$(tail -n +3 .git/make-verify-pr.md)"`
- Any other host, or a dry run: open nothing and print #10 in the output right after the push.
- Profile `evidence: pr-commit`: carry on as `local` and print #18 once, in the final report.

Credits and licence for the adapted method: `references/CREDITS.md`, `references/LICENSE-pstack`.
