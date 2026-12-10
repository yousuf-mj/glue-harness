# Basket

A signed-in shopper adds Tea or Coffee to the basket and the status line shows the new count.

## Sub-features
- Add an item
- Count in the status line

## How to get to it (user POV)
Open the home page, sign in with the seed account, press "Add to basket" next to an item.

## Driving it
1. Go to `/login`, fill the "Email" and "Password" fields, press "Sign in".
2. Press the "Add to basket" button in the Tea row.
3. Read the `status` role: it must say `Basket: 1`.
Save `basket-1-laptop.png`, `basket-1-phone.png` and `basket-1-aria.txt`.

## Gotchas
- The count lives in the data dir. Start from an empty one or the count is wrong.
- Not signed in, the button sends you to `/login`.
