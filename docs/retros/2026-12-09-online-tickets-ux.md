# Self retro: online tickets, stage 1 ux-design so far (9 Dec 2026)

Written by Claude about its own work · Covers three chats on 9 Dec: shape (14:53–17:35), ux-design 1 (18:12–20:35), ux-design 2 (21:33–21:57) · Stage: ux-design, stage 1, not finished · Triage answered by Yousuf, 10 Dec

## Summary
- About 5½ hours across three chats took online tickets from a shape pitch to approved flows. No time budget was set, so there is nothing to compare that with.
- The flows and the 13 decisions held up. Yousuf approved the three flows without changes.
- In the third chat Claude made three avoidable mistakes: a Foundations box written without checking the repo, a board lane built without saying first what it would hold, and a board never looked at.
- Hand-off jobs (repo copy, Glue epic, glossary, `flows.md`) were listed as "not done" in two handovers and carried through three chats.
- Yousuf accepted all five proposed skill changes. They are in PR 73, under Unreleased.

## What went well
- Every "read first" doc and the whole Whiteboard were read before the first question.
- One of the board's three open questions was already settled (decision 6), so it was not asked again.
- The question form had context, trade-offs and a "Discuss this one" option on every question. It was answered in 3 minutes.
- The repo check for a card ID, left open by the shape handover, was done in the next chat.

## Gaps and root causes
| # | Gap | Root cause | Earliest stage that should have caught it |
|---|---|---|---|
| 1 | The "Online price" box said "priced the same way as the door". Yousuf corrected it 16 minutes later: prices come from the admin panel | Foundations was written from the pitch. The repo was not opened in that chat, against the saved rule to check the code first | `ux-design` step 3 |
| 2 | The Foundations lane was built straight away. Three picks were merged into one lane and Yousuf was told afterwards | The form's answer was treated as approval of the output. The saved rules say: confirm what an output will look like, and flag changes before making them | `ux-design` step 3 |
| 3 | The Whiteboard was placed by numbers and never looked at. It is now about 2,000 units tall | The Whiteboard type says not to render unless asked. Same pattern as the admin kit canvas the same evening, so that learning is at count 2 | `ux-design` step 5 |
| 4 | "What they purchased" on the ticket was recorded as ticket type and classes without asking | A guess written down as a decision | The form itself |
| 5 | No time budget for the stage | `ux-design` only gives "under an hour" for Light. Full has no budget | `ux-design`, Pick the size |
| 6 | Checkout approach changed four times in one day (guest checkout, three standard options, sign-up first, one path) | Options were asked one at a time, before the Mobbin research. Side by side, after research, would likely have been one round. Claude's reading; not confirmed by Yousuf | `ux-design` step 1 and 2 order |
| 7 | Question style corrected three times; the two handovers contradict each other | The rule changed during the day and the first handover was not updated | The `me` and `writing` skills (learning already at count 2) |
| 8 | Hand-off debt carried through three chats | Each handover listed it under "not done" and nothing made the next chat do it first | Handovers (`add-to-glue` section 6) |

## Changes applied (Yousuf, 10 Dec; Unreleased, PR 73)
1. `ux-design`, Pick the size: "State a time budget for the stage in agent minutes, as an estimate. Show time used against it as the `me` skill's time rule says, at sign-off and at each hand-off."
2. `ux-design` step 0: "Before stating how the app works today (prices, sign-in, data) at any step, check the repo. If it isn't checked, mark that statement 'not checked'."
3. `ux-design` step 3: "Before adding a lane or section to a Whiteboard, say in two lines what it will hold. Wait for a yes."
4. `ux-design` step 3 (repeat learning, count 2): "Look before showing. Look at a Whiteboard, canvas or wireframe file before showing it to the user. If it can't be looked at, say plainly that it was not looked at."
5. `add-to-glue` section 6: "A 'not done' item that two handovers in a row have listed is done first in the next chat, before new work, or dropped by the owner. Never carry it a third time."

Rules 1, 2 and 4 were reworded and moved after the PR review on 11 Dec, so they don't repeat `me` or step 0. Yousuf approved the changes.

## Checked after the retro
- **Prices:** confirmed in the repo. Door prices are price lists saved in the admin (`/admin/prices`, `src/server/services/prices.ts`); a save applies from the next night that hasn't opened. `priceSale` (`src/shared/door-sale.ts`) reads them. Today it prices the `online` entry type at £0 and gives the beginner deal to the `door` entry type only, so the online-buy mode is new work on both points.

## Still open
- What "what they purchased" means on the ticket: ticket type, classes, price, or all three.
- Gap 6 is Claude's reading and is not confirmed.
- The Whiteboard has still not been looked at as a picture.
- The ux-design stage has no time budget yet. Set one when the screen list exists.
