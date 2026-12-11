# 903 · Rename the basket to the cart in the code

Status: approved
Route: feature
Estimate: 20 min agent time
Depends on: none

Fixture spec for glue-harness spec 021 (dry runs of build-from-spec). Paths are relative to the sample app.

## Summary
- Rename the basket to the cart in the code: `basket.js` becomes `cart.js` and its exported `LABEL` becomes `'Cart'`. Behaviour is unchanged.

## Scope
Rename the basket to the cart in the code: `basket.js` becomes `cart.js` and its exported `LABEL` becomes `'Cart'`. Behaviour is unchanged.

## Out of scope
- Routes, the data file name and the API.

## Behaviour
**Scenario 1: still works.** Given the shopper is signed in, When they add Tea, Then the shop behaves as before.

## Acceptance criteria
- AC-903.1 `basket.js` is renamed to `cart.js`, and its exported `LABEL` is `'Cart'`.
- AC-903.2 Behaviour is unchanged.

## Test cases
- T1 → AC-903.1: the file and the export exist.
- T2 → AC-903.2: drive the basket journey as before, at laptop and phone widths.

## Files likely to change
`basket.js`, `cart.js`, `server.js`
