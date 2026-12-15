---
name: profile-personal
description: Personal profile for Glue. Says where Glue lives, where docs are published and who signs off. Load before any Glue skill runs on a personal setup.
---

## Glue
board: 74ef3f29-ee4e-4a18-9987-c80792cc1b88
board.url: https://claude.ai/artifact/FSVjt7tWMt8kusiq46Kv7y
questions: 52fdd173-d51a-477c-80ea-6ae99ae5517b
questions.url: https://claude.ai/artifact/BFPkNQMBfPQVobkMdmx4ti
# folder: telemetry and backups only
folder: ~/glue/
repos: yousuf-mj/playground-app, yousuf-mj/glue-harness
missed-updates: collection://41c69e9e-1be4-81b6-bb7a-000b29671d6d
missed-updates.url: https://app.notion.com/p/41c69e9e1be48178a0ecdcb040bbda1b
notes: notion
notes.rules: https://app.notion.com/p/43169e9e1be48159b141c2242d04ffea
notes.inbox: collection://43169e9e-1be4-8150-ab9c-000be8005b30
notes.journal: collection://43169e9e-1be4-81ea-859f-000bbad19f44
notes.learnings: collection://43169e9e-1be4-8166-8e06-000b9e6619e3
notes.people: collection://43169e9e-1be4-8135-ae19-000b8243ca8a

## Publish
Repo docs and the claude.ai Project

## Git
glue.git: github
code.git: github

## Verify
where: laptop+cloud
evidence: pr-commit

## Sign-off
me, plus my partner for the product calls `sign-off` names

## Extra rules
The Notion page `notes.rules`

## Connectors
suite: Google + Notion Calendar
calendar.search: notion-calendar-list-events (all events in the range, oldest first)
calendar.create: notion-calendar-create-events
calendar.times: as the tool returns them; show in local time
calendar.day: 09:00–22:00
mail.search: Gmail search_threads
mail.draft: Gmail create_draft

## Standing rules
Before the first step, fetch the Notion page `notes.rules` and apply every rule. Load the Notion tools by keyword, as `add-to-glue`'s Notes rule says. If the fetch fails, say `Standing rules not read: <error>` once and carry on.
