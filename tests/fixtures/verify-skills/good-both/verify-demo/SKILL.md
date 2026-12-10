---
name: verify-demo
description: "Verify skill for the demo shop web app and API. Use to launch, drive and prove behaviour."
---

# Verify: demo shop

Surface: web+service
Covers: server.js, basket.js, package.json
Parallel runs: no (the app keeps one basket file and a fixed default port)
Proven in: laptop (cloud setup unproven)

## Launch
1. Clear old evidence: `rm -rf .verify-evidence && mkdir -p .verify-evidence`.
2. Install the driver once: `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --prefix .claude/skills/verify-demo/scripts`.
3. Start from an empty data dir: `DATA_DIR="$(mktemp -d)" PORT=4317 node server.js > .verify-evidence/server.log 2>&1 & echo $! > .verify-scratch/pid`.
4. Ready when `curl -s localhost:4317/health` returns `ok`, not just an open port.
5. Teardown: stop the process this run started, by the pid you saved, never by name.

## Cloud setup
- `PORT`: the port the app listens on (default 4317)
- `DATA_DIR`: the folder that holds `basket.json`
- Setup script: none needed beyond Node
- One-time checklist: Node and curl are installed.

## Doctor
One read-only check. It passes only if all of these hold:
- the process is up and this run owns the port
- `GET /health` returns `ok`
- `POST /api/login` with the seed account `demo@example.test` returns a token
- the headless browser starts

## Drive
### Web
Handles, in order: ARIA role and accessible name, then a data attribute, never coordinates. Use headless Playwright with `executablePath` from `$CHROME_PATH`. A mapped feature is driven at 1280×800 and 390×844.

### Service
For each mapped feature run the exact `curl` call, signed in with the seed account, check the status code and the body, then check the side effect with a second call.

## Evidence
### Web
Files go in `.verify-evidence/`: `[feature-id]-[step]-laptop.png`, `[feature-id]-[step]-phone.png`, `[feature-id]-[step]-aria.txt`, `port` and `summary.md`.

### Service
Save each step with `scripts/save-exchange.sh`: `.verify-evidence/[feature-id]-[step].txt`. Redact with:

```
scripts/redact-evidence.py --skill-dir .claude/skills/verify-demo .verify-evidence
```

## Cleanup
Stop what this run started. Remove scratch state. Never delete evidence.

## Helpers
- `scripts/redact-evidence.py`: `scripts/redact-evidence.py --skill-dir .claude/skills/verify-demo .verify-evidence`
- `scripts/save-exchange.sh`: `scripts/save-exchange.sh [feature-id] [step] [METHOD] [URL] --header 'Name: value' --data '[body]'`
