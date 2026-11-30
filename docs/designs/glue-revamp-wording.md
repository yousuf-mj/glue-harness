# Wording: Glue revamp

UK spelling. Plain, Jira-style words; no themed wording (standing rules).

| # | Where (screen / state / element) | Job of the text | A: Industry standard | B: Plainer | C: Product voice | Who uses A | Recommended | Chosen | Status |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Board · ticket status `backlog` | Not started yet | Backlog | Not started | Ideas | Jira, Linear | A | Backlog | chosen |
| 2 | Board · ticket status `todo` | Planned, not started | To do | Planned | Up next | Jira, GitHub Projects | A | To do | chosen |
| 3 | Board · ticket status `in_progress` | Being built | In progress | Being built | Working on it | Jira, Linear, GitHub Projects | A | In progress | chosen |
| 4 | Board · ticket status `ready_to_release` | Merged, waiting to deploy | Ready to release | Merged | Waiting to go live | no clear standard | A | Ready to release | chosen |
| 5 | Board · ticket status `done` | Deployed | Done | Live | Shipped | Jira, Linear, GitHub Projects | A | Done | chosen |
| 6 | Board · ticket status `wont_do` | Dropped | Won't do | Dropped | Not doing | Jira ("Won't Do") | A | Won't do | chosen |
| 7 | Board · chip for `readyFor: build` | Spec approved, can be built | Ready to build | Spec approved | Ready | no clear standard | A | Ready to build | chosen |
| 8 | Board · level names | What each level is called | Project / Epic / Ticket | – | – | Jira | A | Project / Epic / Ticket | chosen |
| 9 | Board · section names | Other areas of the board | Inbox / Pull requests / Catch-up | – | – | Linear (Inbox), GitHub (Pull requests) | A | Inbox / Pull requests / Catch-up | chosen |
| 10 | Board · ticket fields | Field labels | Assignees / Docs / Stages done / Name | – | – | Jira (Assignee) | A | Assignees / Docs / Stages done / Name | chosen |

Rows 1–7 chosen by you, 2026-11-30 (sign-off of the round 1 design). Rows 8–10 chosen during elephant-plan, 2026-11-30.
