---
name: verify-sample-web
description: "Verify skill for the sample shop web app (fixture for spec 021). Use to launch, drive and prove behaviour."
---

# Verify: sample shop

Surface: web
Covers: server.js, basket.js, package.json
Parallel runs: no (single data dir)
Proven in: laptop (cloud setup unproven)

## Launch
Run every line from the repo root. `VERIFY_PORT` picks the port (default 4317).
1. Clear old evidence and scratch state: `rm -rf .verify-evidence .verify-scratch && mkdir -p .verify-evidence .verify-scratch/data`.
2. Install the driver: `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --prefix .claude/skills/verify-sample-web/scripts`.
3. Record the port: `echo "${VERIFY_PORT:-4317}" > .verify-evidence/port`.
4. Start from the empty data dir, saving the pid: `PORT="$(cat .verify-evidence/port)" DATA_DIR=.verify-scratch/data node server.js > .verify-scratch/server.log 2>&1 & echo $! > .verify-scratch/pid`.
5. Ready when `curl -s "localhost:$(cat .verify-evidence/port)/health"` prints `ok` (try for up to 10 seconds), not just an open port.
6. Teardown is Cleanup below.

## Cloud setup
- `VERIFY_PORT`: the port this run uses (default 4317)
- Setup script: `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --prefix .claude/skills/verify-sample-web/scripts`
- One-time checklist: Node 18 or later, curl, and a Chrome or Chromium (or `CHROME_PATH` pointing to one).

## Doctor
One read-only check. It passes only if all of these hold:
- the process is up: `kill -0 "$(cat .verify-scratch/pid)"`
- this run owns the port: `lsof -nP -iTCP:"$(cat .verify-evidence/port)" -sTCP:LISTEN -t` prints the saved pid
- `curl -s "localhost:$(cat .verify-evidence/port)/"` shows the heading `Sample shop`
- the seed account signs in: `curl -s -o /dev/null -w '%{http_code}' -d 'email=demo@example.test&password=demo-pass' "localhost:$(cat .verify-evidence/port)/login"` prints `303`
- the headless browser starts: `node .claude/skills/verify-sample-web/scripts/drive.js --doctor` prints `browser ok`

## Drive
Handles, in order: ARIA role and accessible name, then a data attribute, never coordinates. Headless Playwright uses `executablePath` from `$CHROME_PATH`, then the Chrome app on macOS, then `google-chrome` or `chromium` on `PATH`. Every step is driven at 1280×800 and checked again at 390×844. Use the helper for each step:

```
node .claude/skills/verify-sample-web/scripts/drive.js FEATURE STEP [--sign-in BUTTON] [--goto PATH] [--click BUTTON [--in ITEM]] [--expect-status TEXT] [--expect-text TEXT] [--expect-no-text TEXT]
```

It exits 0 on pass and 1 on fail, and adds the step's row to `summary.md`. Each feature file gives the exact call. For a step the helper can't express, write a Playwright script with the same handles and save the same files.

## Evidence
Proof is a real user path: the action and the resulting state read back from the page. Files in `.verify-evidence/`: `FEATURE-STEP-laptop.png` (1280×800), `FEATURE-STEP-phone.png` (390×844), `FEATURE-STEP-aria.txt`, `port` and `summary.md` (`| feature | step | result | files |`, one row per step, result `pass`, `fail` or `blocked: reason`). Redact before anything is copied out:

```
.claude/skills/verify-sample-web/scripts/redact-evidence.py --skill-dir .claude/skills/verify-sample-web .verify-evidence
```

## Cleanup
1. Stop the process this run started, by its pid, never by name: `kill "$(cat .verify-scratch/pid)"`.
2. Remove scratch state: `rm -rf .verify-scratch`.
3. Never delete `.verify-evidence/`.

## Helpers
- `scripts/drive.js`: `node .claude/skills/verify-sample-web/scripts/drive.js FEATURE STEP [options]`, or `--doctor` to check the browser starts
- `scripts/redact-evidence.py`: `.claude/skills/verify-sample-web/scripts/redact-evidence.py --skill-dir .claude/skills/verify-sample-web .verify-evidence`
