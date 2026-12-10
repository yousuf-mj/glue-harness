# Basket

A signed-in shopper adds Tea or Coffee to the basket and the status line shows the new count.

## Sub-features
- Add an item
- Count in the status line

## How to get to it (user POV)
Open the home page, sign in with the seed account, press "Add to basket" next to an item.

## Driving it
1. `POST /api/login` with `{"email":"demo@example.test","password":"demo-pass"}`: expect 200 and a `token`.
2. `POST /api/basket` with `Authorization: Bearer` and the token, body `{"item":"tea"}`: expect 201 and `{"count":1}`.
3. `GET /api/basket`: the count must be 1 (the side effect).
Save each call with `scripts/save-exchange.sh basket 1 ...`.

## Gotchas
- The count lives in the data dir. Start from an empty one or the count is wrong.
- Not signed in, the button sends you to `/login`.
