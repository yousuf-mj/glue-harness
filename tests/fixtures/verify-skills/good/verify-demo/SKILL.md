---
name: verify-demo
description: "Verify skill for the demo shop web app. Use to launch, drive and prove behaviour."
---

# Verify: demo shop

Surface: web
Covers: server.js, basket.js, package.json
Parallel runs: no (the app keeps one basket file and a fixed default port)
Proven in: laptop (cloud setup unproven)

## Launch
1. Clear old evidence: `rm -rf .verify-evidence && mkdir -p .verify-evidence`.
2. Install the driver once: `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --prefix .claude/skills/verify-demo/scripts`.
3. Start from an empty data dir: `DATA_DIR="$(mktemp -d)" PORT=4317 npm start > .verify-evidence/server.log 2>&1 &`.
4. Ready when `curl -s localhost:4317/` returns the heading `Demo shop`, not just an open port.
5. Teardown: stop the process this run started, by the pid you saved, never by name.

## Cloud setup
- `PORT`: the port the app listens on (default 4317)
- `DATA_DIR`: the folder that holds `basket.json`
- Setup script: `npm install --prefix .claude/skills/verify-demo/scripts`
- One-time checklist: a Chrome or Chromium is installed, or `CHROME_PATH` points to one.

## Doctor
One read-only check. It passes only if all of these hold:
- the process is up and this run owns the port
- `GET /` shows the heading `Demo shop`
- the seed account `demo@example.test` can sign in
- the headless browser starts

## Drive
Handles, in order: ARIA role and accessible name, then a data attribute, never coordinates. Use headless Playwright with `executablePath` from `$CHROME_PATH`, then the Chrome app path on macOS, then `google-chrome` or `chromium` on `PATH`. A mapped feature is driven at 1280×800 and 390×844. Run `cmd > out.txt 2>&1` style redirects freely.

## Evidence
Proof is a real user path, the action and the resulting state, and any side effect checked. Files go in `.verify-evidence/`: `<feature-id>-<step>-laptop.png`, `<feature-id>-<step>-phone.png`, `<feature-id>-<step>-aria.txt`, `port` and `summary.md`. Redact with:

```
scripts/redact-evidence.py --skill-dir .claude/skills/verify-demo .verify-evidence
```

A `<button>` that is only visible after sign-in needs the seed account.

## Cleanup
Stop what this run started. Remove scratch state. Never delete evidence.

## Helpers
- `scripts/redact-evidence.py`: `scripts/redact-evidence.py --skill-dir .claude/skills/verify-demo .verify-evidence`
