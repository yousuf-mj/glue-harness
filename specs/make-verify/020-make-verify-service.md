# 020 · make-verify: service and API apps

Status: done
Route: feature
Estimate: 2 h agent time, approval to merged PR (estimate)
Measured: 11 min, first to last build commit · 9 ACs · real run yes · PR #77
Depends on: 019
Ships in: glue-core, next minor release (version set at release)
Design: [docs/designs/make-verify.md](../../docs/designs/make-verify.md) (sections 3.1, 3.2); wording: [docs/designs/make-verify-wording.md](../../docs/designs/make-verify-wording.md)
Design impact: none. Section 3.2 of the design already covers `Surface: service` and `web+service`.

## Summary
- After this slice, `make-verify` also handles apps that are an HTTP service or API, and apps with both a web page and an API.
- The generated verify skill drives the service with exact `curl` calls and saves each request and response as redacted text evidence.
- The checker enforces the extra structure, and the sample app gets an API to test against.
- Status: Signed off 2026-12-09 (by you).

## Scope
Service and both-surface support in make-verify, a helper script for saving request/response evidence, the checker rules for it, and the sample app's API.

## Out of scope
- CLI, TUI, iOS, Android and desktop apps (still wording #6).
- GraphQL, WebSocket and gRPC specifics: the recipe uses plain HTTP with `curl`.
- build-from-spec use (021) and cloud evidence (022).

## Behaviour
**Scenario 1: surface (019 step 4).** make-verify decides the surface from routes, an OpenAPI file, handlers and the absence or presence of a front end: `web`, `service` or `web+service`. Anything else prints wording #6 and stops. This replaces 019 AC-19.5 for service and both-surface apps; they are now supported, and the skill's supported-surfaces list, which fills the `<supported surfaces>` placeholder in #6, becomes `web and service` (019 had `web`). 020 adds #30 to `references/wording.md`.

**Scenario 2: service-only skill.** Given `Surface: service`, make-verify writes `Drive` and `Evidence` as plain sections of exact `curl` calls (no `### Web`), the Doctor checks the process, the port, the build and that a seed account can obtain a credential, and no browser is required.

**Scenario 2b: service-only files.** A service-only skill has no Playwright lines in Launch and ships no `scripts/package.json`; the checker never requires one.

**Scenario 3: both surfaces.** Given `Surface: web+service`, `## Drive` and `## Evidence` each hold `### Web` then `### Service`. The Doctor also starts the headless browser.

**Scenario 4: driving a service.** For each mapped feature, the recipe shows the exact `curl` call, signs in with a seed account from the repo's seed or fixture files, checks the status code and the body, and checks side effects (for example the row or basket count the call should change) with a second call.

**Scenario 5: saving evidence.** Each step is saved with `scripts/save-exchange.sh <feature-id> <step> <METHOD> <URL> [--header 'Name: value']… [--data <body>]`, which writes `.verify-evidence/<feature-id>-<step>.txt` (contract C2) and prints the response status. After the proof run, redaction runs over the folder as in 019.

## Contracts
**C1 Surface.** `Surface: service` or `Surface: web+service` are now valid header lines (019 C3 listed `web`).

**C2 exchange file** `.verify-evidence/<feature-id>-<step>.txt`, exactly:
```
# Request
<METHOD> <URL>
<request header lines>

<request body, or nothing>

# Response
<status code> <reason, if any>
<response header lines>

<response body>
```

**C3 `scripts/save-exchange.sh <feature-id> <step> <METHOD> <URL> [--header 'Name: value']… [--data <body>]`** (bash, executable, ships in the new skill's `scripts/`, copied from `core/skills/make-verify/scripts/`). It runs `curl -sS -L --max-time 30 -X <METHOD> <URL>`, passing each `--header` as `-H` and the body as `--data-binary`, with `-D <temp file>` for response headers and `-o <temp file>` for the body, so it knows the request exactly. It creates `.verify-evidence/` under the git top level if missing, writes the C2 file, prints only the final status code on stdout, and exits 0 if curl succeeded (whatever the status), 1 if curl failed, 2 on missing arguments (`save-exchange: usage: <feature-id> <step> <METHOD> <URL> [--header …] [--data …]`). Build corrections (from the fresh-context review, within C3's intent): `-q` first so a user's `~/.curlrc` cannot print the request; `--url <URL>` so a URL starting with `-` is a URL; the body is passed from a temp file (`--data-binary @<file>`) so a body starting with `@` is sent as written; `<feature-id>` and `<step>` must match `[a-z0-9]+(-[a-z0-9]+)*` (else exit 2); `LC_ALL=C` for byte-safe header handling; a failed write of the evidence file exits 1. The response in the file is the last header block of the `-D` file; earlier blocks (redirects, `100 Continue`) are dropped. The reason phrase may be empty (HTTP/2): the line is then just `<status code>`. On exit 1 no C2 file is written. It never prints headers or bodies.

**C4 Helpers section.** For a skill whose `Surface:` includes `service`, `## Helpers` lists `scripts/save-exchange.sh` with its invocation.

**C5 checker additions** (extends 019 C6):

| Check | Problem text |
|---|---|
| `Surface:` is one of `web`, `service`, `web+service` | `missing or malformed line: Surface` |
| With `web+service`, `## Drive` and `## Evidence` each contain `### Web` then `### Service` | `missing subsection: <Drive\|Evidence> / <Web\|Service>` |
| With `service` only, no `### Web` heading anywhere | `unexpected subsection: Web` |
| With `service` or `web+service`, `scripts/save-exchange.sh` exists and is executable | `script missing or not executable: scripts/save-exchange.sh` |

**C6 sample app API** (added to `tests/fixtures/sample-web/server.js`, sharing `basket.json` with the web page). A token is kept in memory and is valid until the server restarts. `POST /api/login` with JSON `{"email","password"}` of the seed user → 200 `{"token":"<hex string>"}`; otherwise 401 `{"error":"unauthorised"}`. `GET /api/items` → 200 `[{"id":"tea","name":"Tea"},{"id":"coffee","name":"Coffee"}]`. `GET /api/old-items` → 301 with `Location: /api/items`. `GET /api/basket` with `Authorization: Bearer <token>` → 200 `{"count":<n>,"items":["tea",…]}`. `POST /api/basket` with that header and `{"item":"tea"}` → 201 `{"count":<n>}`; an unknown item → 422 `{"error":"unknown item"}`; a missing or invalid token → 401 `{"error":"unauthorised"}`.

## Error and edge cases
| Case | Result |
|---|---|
| No seed or fixture credential for the API | Prove a journey that needs none (for example `GET /api/items`); mark the rest `blocked: seed lacks <x>` (wording #17) |
| A call returns a status other than the expected one | The step is `fail` in `summary.md` with the actual status; the proof run continues to cleanup |
| `curl` fails (connection refused) | `save-exchange.sh` exits 1; Doctor failed to catch it, so the run adds wording #30 to the feature's Gotchas |
| Evidence text contains a token, bearer or `Authorization` header | Redacted by 019 C7; a surviving match stops the run |

## Acceptance criteria
- AC-20.1 For a service-only or both-surface app, make-verify no longer stops with #6, and writes `Surface: service` or `Surface: web+service`.
- AC-20.2 A both-surface skill has `### Web` then `### Service` under `## Drive` and `## Evidence`; a service-only skill has no `### Web`.
- AC-20.3 `scripts/save-exchange.sh` behaves as C3: the C2 file including the request headers and body, the printed status, exit codes 0, 1 and 2, a redirect leaving only the final response, a response with no reason phrase, and nothing from the exchange printed to the terminal.
- AC-20.4 `check-verify-skill.py` enforces every C5 row with its exact problem text.
- AC-20.5 The generated service recipe signs in with a seed account, checks status and body, and checks one side effect with a second call.
- AC-20.6 An exchange file containing the sample app's login token and a bearer header is redacted by `redact-evidence.py`, and `--check-only` then exits 0.
- AC-20.8 A call that returns an unexpected status makes its step `fail` in `summary.md`, and a `curl` failure writes no exchange file and adds #30 to the feature's Gotchas.
- AC-20.7 The sample app's API behaves as C6, and the basket count seen through the API matches the count shown on the web page.

## Test cases
| Layer | What | New tests |
|---|---|---|
| Unit (script) | `save-exchange.sh`, checker rows | `scripts/test_save-exchange.sh`; new cases in `scripts/test_check-verify-skill.sh` |
| Fixture | Sample app API | new cases in `scripts/test_sample-web.sh` |
| Skill dry run | make-verify on the sample app as service and as both | one agent dry run (T4) |

- T1 → AC-20.4: add bad fixtures under `tests/fixtures/verify-skills/` for each C5 row, plus a good service-only and a good both-surface skill.
- T2 → AC-20.3, AC-20.6: `test_save-exchange.sh` runs the script against the sample app (login, basket add, `GET /api/old-items`) and checks the file, status output, exit codes and that redaction cleans the login response. A second case puts a stub `curl` on `PATH` that writes an HTTP/2-style header block with no reason phrase and a `100 Continue` block first.
- T3 → AC-20.7: extend `test_sample-web.sh` with the C6 calls and the web-versus-API count check.
- T4 → AC-20.1, AC-20.2, AC-20.5: dry run as in 019 T6 on a copy of the sample app with the web routes removed (service-only) and on the full sample app (both). Expect the checker `ok`, the right `Surface:` line, the right subsections, and a `summary.md` row per API step.

## Files likely to change
`core/skills/make-verify/SKILL.md`; `core/skills/make-verify/references/wording.md` (adds #30); `scripts/test_make-verify-wording.sh` (now covers #30); `core/skills/make-verify/scripts/check-verify-skill.py`; new `core/skills/make-verify/scripts/save-exchange.sh`; `tests/fixtures/sample-web/server.js`; `tests/fixtures/verify-skills/`; `scripts/test_check-verify-skill.sh`; `scripts/test_sample-web.sh`; new `scripts/test_save-exchange.sh`; `CHANGELOG.md`; `core/.claude-plugin/plugin.json`; `specs/make-verify/README.md`.

## Docs and guides to update
- `CHANGELOG.md`: one entry for service and API support and `save-exchange.sh`.
- `README.md`: none.
- `GLOSSARY.md`: none.

## Non-functional requirements
`save-exchange.sh` needs only `bash` and `curl`, uses a fixed 30-second `--max-time`, and never echoes bodies or headers to the terminal.

## Decisions
- Plain HTTP with `curl` only in v1 (design, 2026-12-07).
- Request and response go in one text file per step, redacted like all text evidence (design).
- The `save-exchange.sh` helper, with structured arguments, keeps the evidence format identical across apps (you, 2026-12-09).

## Your actions
Nothing to action. Approved 2026-12-09 (by you), so build-from-spec can build it.
