# Features

- [login](login.md): sign in with the seed account and see who is signed in
- [basket](basket.md): add an item to the basket and see the count change

## Baseline preconditions
The app is running from an empty data dir (Launch). The seed account `demo@example.test` exists (from `server.js`).

## Driving conventions
Use ARIA role and accessible name first, then a data attribute. Never click coordinates. Use `scripts/drive.js` for each step.

## Proof rules
A step passes only when the resulting state is read back from the page. A journey whose seed data lacks a precondition is reported as `blocked: seed lacks x` in its Gotchas and in `summary.md`, never a pass.
