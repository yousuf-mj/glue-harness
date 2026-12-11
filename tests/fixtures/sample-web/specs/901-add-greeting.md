# 901 · Greet the signed-in shopper

Status: approved
Route: feature
Estimate: 30 min agent time
Depends on: none

Fixture spec for glue-harness spec 021 (dry runs of build-from-spec). Paths are relative to the sample app.

## Summary
- When signed in, the home page greets the shopper by name: `Hello, demo`.

## Scope
Add a greeting line to the home page for a signed-in shopper. This is a new user journey, `greeting`.

## Out of scope
- Any change to sign-in, the basket or the API.

## Behaviour
**Scenario 1: signed in.** Given the shopper is signed in with the seed account, When they open `/`, Then the page shows the text `Hello, demo`.

**Scenario 2: signed out.** Given nobody is signed in, When they open `/`, Then the page doesn't show `Hello, demo`.

## Acceptance criteria
- AC-901.1 Signed in, `/` shows `Hello, demo`.
- AC-901.2 Signed out, `/` doesn't show `Hello, demo`.

## Test cases
- T1 → AC-901.1, AC-901.2: drive `/` signed in and signed out, at laptop and phone widths.

## Files likely to change
`server.js`
