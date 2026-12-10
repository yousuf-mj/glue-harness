# Login

A shopper signs in with the seed account and the page header says who is signed in.

## Sub-features
- Sign in with email and password
- Header shows the signed-in account

## How to get to it (user POV)
Open the home page, follow "Sign in", fill Email and Password, press the "Sign in" button.

## Driving it
1. Sign in and read the header:
   `node .claude/skills/verify-sample-web/scripts/drive.js login 1 --sign-in "Sign in" --expect-text "Signed in as demo@example.test"`

## Gotchas
- Sessions live in memory: a restart signs everyone out.
- A wrong password shows "Wrong email or password" with status 401.
