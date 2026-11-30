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
| 11 | `inbox.md` line when there's no board | Record an event in the folder | `- <date> · <event>: <id> · <links> (from add-to-quest)` | `- <date> <event> <id>` | `- <date> · Glue heard: <event> · <id>` | journal open-loop lines | A | | proposed |
| 12 | Chat, profile missing | Ask which profile | Which profile applies: personal or work? | Is this personal or work? | Which Glue should I use, personal or work? | no clear standard | A | | proposed |
| 13 | Unattended report, profile missing | Say nothing was recorded | Glue not updated: no profile | No profile, so Glue wasn't updated | Skipped Glue: no profile loaded | no clear standard | A | | proposed |
| 14 | Chat, repo guard | Ask before recording an unlisted repo | `<repo>` isn't in this profile's repos. Record it on the board? | `<repo>` isn't listed. Add it to the board anyway? | `<repo>` isn't one of yours here. Put it on the board? | no clear standard | A | | proposed |
| 15 | Chat, board write failed, no Notion | Say what failed | Glue not updated: `<error>` | Couldn't update Glue: `<error>` | Glue missed this: `<error>` | no clear standard | A | | proposed |
| 16 | Chat, folder not reachable | Say the folder can't be reached | Glue folder not reachable | Can't reach ~/glue/ | Can't open your Glue folder | no clear standard | A | | proposed |
| 17 | Owl focus, empty `repos:` | Say repo checks are skipped | No repos set in the profile | No repos to check | Skipping repos: none in the profile | no clear standard | A | | proposed |
| 18 | Session start, folder missing | Say how to create the folder | Glue folder not found at ~/glue/. Create it from the glue-files template in the harness-core plugin. | No ~/glue/ folder yet. Copy the glue-files template from harness-core. | Glue has no folder yet: copy glue-files from harness-core to ~/glue/. | no clear standard | A | | proposed |
| 19 | Session start, no standing rules file | Say rules weren't loaded | Glue: ~/glue/standing-rules.md not found. Standing rules not loaded. | No standing rules file, so none loaded | Standing rules missing; carrying on without them | no clear standard | A | | proposed |
| 20 | Migration, backup check failed | Stop and say why | Backup check failed: `<collection>` `<expected>` vs `<found>`. Nothing was renamed. | Backup doesn't match the board (`<collection>`). Nothing changed. | Stopped: backup and board differ in `<collection>`. Nothing renamed. | no clear standard | A | | proposed |
| 21 | Migration, no backup | Refuse to rename | No checked backup for this board. Run step 1 first. | Take a backup first (step 1) | Can't rename without a checked backup. Run step 1. | no clear standard | A | | proposed |
| 22 | Migration, late changes | Stop and list documents | Stopped: `<n>` documents changed after the backup: | `<n>` documents changed since the backup. Stopped. | Paused: `<n>` documents changed after the backup: | no clear standard | A | | proposed |
| 23 | Migration, verify ok | Say all checks passed | Verify passed | All checks passed | Everything checks out | no clear standard | A | | proposed |
| 24 | Migration, verify failed | Name the failed check | Verify failed: `<check>` | Check failed: `<check>` | Not right yet: `<check>` | no clear standard | A | | proposed |
| 25 | Chat, one-time folder move | Say the script folder moved | Moved ~/glue/.harness/ to ~/glue/.glue/ | Renamed .harness/ to .glue/ | Tidied up: .harness/ is now .glue/ | no clear standard | A | | proposed |

Rows 1–7 chosen by you, 2026-11-30 (sign-off of the round 1 design). Rows 8–10 chosen during elephant-plan, 2026-11-30.
