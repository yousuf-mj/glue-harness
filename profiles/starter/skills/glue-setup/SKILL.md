---
name: glue-setup
description: "First-time setup for Glue, and changes to it later: asks a few questions, then creates a private profile and a task list in the person's Notion, or in a folder. Use on 'set up Glue', 'change my Glue setup', 'build my voice', or when profile-starter finds no profile."
---

# Set up Glue

For someone who may not be technical. Use plain words, one question per message, and no tool names. Offer choices to tap when the question tool is available.

## 1. Check what's there
If `profile-starter` hasn't looked for a profile in this chat yet, load it and do its "Find the profile" first.
Use the page or file that `profile-starter` found.
- **Nothing, after a search that worked, or Notion isn't connected:** go to section 2.
- **Notion can't be reached:** say so with the error, and stop. A profile may already exist, so ask nothing and create nothing.
- **`setup: started`:** say "Your setup wasn't finished, so I'll pick it up." Keep every answer already on the page and ask only what's missing. Then finish section 3.
- **`setup: done`:** ask what they want to change, change only that, read it back and reply with the link. Never create a second page or task list.

## 2. Ask
Say how many questions there are. "Skip" is always an answer: use the default and say which one you used.

| # | Question | Default |
|---|---|---|
| 1 | Where should I keep your things? **Notion** (recommended: works on your phone), or **a folder on this computer** (doesn't work on a phone) | Notion |
| 2 | What should I call you? | Their Notion name |
| 3 | Which areas do your tasks fall into? For example: Work, Home, a side project | General |
| 4 | Who do you often wait on? First names are fine | No one |
| 5 | Which time zone are you in? Suggest the one the session shows | The session's |
| 6 | Which spelling: UK, US or Australian? | UK |
| 7 | How should I reply: **short and plain**, or **more detail**? | Short and plain |
| 8 | Shall I learn how you write? Paste 5 to 10 things you wrote yourself, such as messages, emails or posts. You can do this later | Later |

**After question 1, before the rest:** if they chose Notion and it isn't connected, say: "Connect Notion first: open Claude's settings, choose Connectors, then Notion. Then say 'set up Glue'." Stop there and create nothing.

**Voice (question 8).** Use only text they say they wrote. Skip anything written by an AI or by someone else. Turn it into short rules: how it sounds, greetings and sign-offs, words they use, words they never use, emojis. Show the rules and save them only after a yes. Save the rules only: never the samples, names or private details from them. With fewer than 5 pieces, say the voice is a rough guess and offer to improve it later.

## 3. Create
**Notion**
1. Create the page `Glue profile` as a private draft page, with no parent. Fill it from the template below with `setup: started`.
2. Create the database `Tasks` inside that page, unless the page already holds one:
   ```sql
   CREATE TABLE ("Task" TITLE, "Area" SELECT('<area>':blue), "Status" SELECT('Idea':purple, 'To do':gray, 'Doing':blue, 'Waiting':yellow, 'Done':green, 'Dropped':default), "Due" DATE, "Waiting on" SELECT('<name>':orange), "Last edited" LAST_EDITED_TIME)
   ```
   Add one option per area and per person. An option can't contain a comma. With no people, write `"Waiting on" SELECT`.
3. Fetch the database for its `collection://` id, then write it on the page as `tasks.tracker:`.
4. Add the views, skipping any that exist. All are tables showing Task, Area, Status, Due and Waiting on:
   - `This week`: `FILTER ("Status" = "Doing" OR ("Due" <= "one_week_from_now" AND "Status" IN ("To do", "Waiting"))); SORT BY "Due" ASC`
   - `Waiting on <name>`, one per person: `FILTER "Status" = "Waiting" AND "Waiting on" = "<name>"`
   - `Ideas`: `FILTER "Status" = "Idea"`
5. Set `setup: done`. Fetch the page and the database to check both, then reply with their two links.

If a step fails, say which step and the error, leave `setup: started`, and say that "set up Glue" carries on from there.

**A folder on this computer**
1. In the Claude app, first ask for access to `~/glue` and work in the connected folder (`$HOME/mnt/glue`). If access is refused or fails, say so, offer Notion instead, and create nothing. Never write to the session's own `~/glue/`: it disappears.
2. Copy glue-core's `templates/glue-files/` to the folder. Never overwrite a file that exists.
3. Write `profile.md` there from the template, with `folder: ~/glue/` in place of the `owner:`, `tasks:` and `tasks.tracker:` lines.
4. Read it back, set `setup: done`, and reply with its path. Say that this setup doesn't work on a phone.

## 4. Finish
Three lines: where their things are, two things to try ("Tell me everything on your mind" and "Owl, what should I do next?"), and that "change my Glue setup" changes any answer.

Then do what they first asked for, if setup interrupted something.

## Profile template
Leave a blank line between key lines, so Notion keeps each on its own line.

```
## Glue
owner: <Notion user id>
setup: started
mode: light
board: none
tasks: notion
tasks.tracker: collection://<id>

## Person
name: <name>
id: <name in lower case, words joined by hyphens>
timezone: <IANA name, for example Australia/Sydney>
spelling: <UK, US or Australian>
people: <names, comma-separated>
areas: <areas, comma-separated>

## Reading
<short and plain:>
- Short replies. Plain words. No jokes, themes or decorative emoji.
- At most 3 items in a list. One question at a time.
<or more detail:>
- Give the reasons and the options, then a recommendation.
- One question at a time.

## Voice
<their rules, or leave empty>

## Rules
```
