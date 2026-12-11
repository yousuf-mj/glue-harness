# 902 · Rename the "Add to basket" button

Status: approved
Route: feature
Estimate: 20 min agent time
Depends on: none

Fixture spec for glue-harness spec 021 (dry runs of build-from-spec). Paths are relative to the sample app.

## Summary
- The button next to each item reads "Add to cart" instead of "Add to basket".

## Scope
Rename the "Add to basket" button on the home page to "Add to cart". Only the button's text changes: it still adds the item to the basket, and the status line still reads `Basket: n`.

## Out of scope
- The status line, the API and the data file.

## Behaviour
**Scenario 1: renamed button.** Given the shopper is signed in, When they open `/`, Then each item has a button named "Add to cart" and none named "Add to basket".

**Scenario 2: it still adds.** Given the shopper is signed in on `/`, When they press "Add to cart" next to Tea, Then the status line reads `Basket: 1`.

## Acceptance criteria
- AC-902.1 Each item's button is named "Add to cart"; no button is named "Add to basket".
- AC-902.2 Pressing "Add to cart" next to Tea makes the status line read `Basket: 1`.

## Test cases
- T1 → AC-902.1, AC-902.2: drive the basket journey with the new button name, at laptop and phone widths.

## Files likely to change
`server.js`
