# Work board: design review and fixes (15 Dec 2026)

Board: the Glue · Work artifact (`3d712498-0bf9-4bc9-b5fe-ada5baaa1a99`), page source in `profiles/work/board/index.html`. Live version after this change: `1797333608-014b`.

Pictures: `laptop-light.png`, `laptop-dark.png`, `phone-light.png`, `phone-dark.png` (after), `before-laptop-light.png`, `before-phone-dark.png`. They are local renders of the page with the stand-in data in `tests/fixtures/work-board/` and the clock at 11:20, not screenshots of the claude.ai viewer.

## What the review found and what changed

| # | Finding | Severity | Change |
|---|---|---|---|
| 1 | Phone: priority, status and date pills sit beside the title and squeeze it to one word per line (#2, #5 in the old picture) | blocker | Under 600 px the pills go on their own row under the title |
| 2 | Each row shows the created date in the same place and style as a due date, so "2 Dec" reads as a deadline | major | Rows show only due dates and today's slot; created dates are gone from the list |
| 3 | Items written by add-to-glue on a board use `desc` and have no `num`, so they would show "#" with no number and "undefined" as the description once the work profile switches to the board | major | The page reads `description` or `desc`, and leaves out the number when there is none |
| 4 | Phone: Today rows give the text a narrow column beside the pill and Start button, so titles wrap one word per line | major | Text takes the full width; the pill or Start button goes under it |
| 5 | Next focus sits on its own row and looks the same as Pause or Extend, though it is the main action | major | One row of focus actions; Next focus is the filled green button (white on `#2e7d3e`, 5.1:1) |
| 6 | Start buttons in Today are 32 px high | nit | 36 px (WCAG 2.2 AA target size is 24 px) |

Kept from the 15 Dec hand-off: one Next focus button, one Extend +15 button, the current focus in green, and Next focus marks the linked item done.

## Not changed
- Colours, type and the two-column laptop layout: the review found nothing that changes how they work.
- Owl's skill still doesn't know `breaks`, `planIdx`, `ticketId`, `owl/today`, priorities, end dates or merges (open loop, see the Glue hand-off).
