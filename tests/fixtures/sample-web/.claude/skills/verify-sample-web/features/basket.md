# Basket

A signed-in shopper adds Tea to the basket and the status line shows the new count.

## Sub-features
- Add an item
- Count in the status line

## How to get to it (user POV)
Sign in with the seed account, then on the home page press "Add to basket" next to Tea.

## Driving it
1. Add Tea and read the status line:
   `node .claude/skills/verify-sample-web/scripts/drive.js basket 1 --sign-in "Sign in" --click "Add to basket" --in Tea --expect-status "Basket: 1"`

## Gotchas
- The count lives in the data dir: drive this once per Launch, or the count is above 1.
- Not signed in, the button sends you to `/login`.
