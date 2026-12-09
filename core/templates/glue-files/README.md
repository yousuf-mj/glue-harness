# Glue

Used by profiles without `notes: notion`.

- `inbox.md`: quick captures not filed yet
- `learnings.md`: one line per learning (see below)
- `standing-rules.md`: approved company rules, loaded every session
- `projects/<slug>/`: a piece of work (docs, decisions.md, notes)
- `areas/`: ongoing responsibilities (team, 1:1s, hiring, on-call)
- `resources/`: reference (systems, `people/` profiles, how-tos)
- `archive/`: finished projects
- `owl/`: Owl's focus and sweep records when there is no board
- `backups/`: board backups before a migration

Learning line:
`- YYYY-MM-DD | <skill> | correction|note|estimate | <what happened> → <what I wanted> | why: <reason> | count: <n>[ | seen: YYYY-MM-DD, YYYY-MM-DD][ | promoted: YYYY-MM-DD]`
Estimates add `est: <time> actual: <time>`.

- The leading date is the first time it happened.
- Before adding a correction, look for one with the same skill and the same lesson (the same "what I wanted", even if the situation differs). If there is one, add 1 to its `count` and add today's date to `seen:` instead of adding a line. The first repeat creates `seen: <leading date>, <today>`.
- `promoted:` is the date retro turned the line into a skill edit you approved.

Nothing in this folder goes to GitHub.
