# Features

- [basket](basket.md): add items to the basket and see the count change

## Baseline preconditions
The app is running with an empty data dir. The seed account `demo@example.test` exists.

## Driving conventions
Use ARIA role and accessible name first. Never click coordinates.

## Proof rules
A step passes only when the resulting state is read back. A journey whose seed data lacks a precondition is reported as `blocked: seed lacks <x>` in its Gotchas, never a pass.
