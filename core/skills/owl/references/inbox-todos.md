# Inbox to-dos (spec 027)

Owl's section 1 reads these rules in the Claude app, where `scripts/inbox_todos.py` can't run. They give the same result as the script; keep the two in step.

## Which lines are to-dos
A to-do is a line in `inbox.md` that:
- matches `- YYYY-MM-DD · <text>` or `- YYYY-MM-DD · P<n> · <text>`, where `<n>` is 1, 2 or 3
- is dated today or earlier (the user's time zone). A future-dated line is a reminder for that date: skip it until then
- has text that doesn't start with `Idea:`, `Stage finished:`, `PR opened:`, `PR merged:`, `Deploy succeeded:` or `Note:`
- has text that doesn't contain `(handoff)`

Skip ticked lines (`- [x] …`) and lines that don't start with `- `.

## Order
1. `P1`, then `P2`, then `P3`, then lines with no priority.
2. Within each, the oldest date first.
3. On the same date, the order in the file.

Keep the first 3. If none are left, show `📝 No open to-dos`.

## Slots
Take the gaps on the `📅 Free:` line, in 24-hour time, and merge any that overlap. Cut each into 30-minute pieces from its start (a 10:00–10:45 gap gives 10:00–10:30 only). Sort all pieces, earliest first. Give the first to-do the earliest piece, the next to-do the next piece, and so on, without reusing one. A to-do left without a piece gets `no slot`. With `📅 Free: none today`, every to-do gets `no slot`. When the calendar isn't connected, there are no slots: leave out `· 🕒 <slot>`.

## What each to-do shows
The priority (`P1`, `P2`, `P3`, or `-` for none), the slot, and the text after the priority, exactly as in the file.
