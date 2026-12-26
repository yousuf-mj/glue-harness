---
description: Pull the latest Glue plugins from GitHub and update the core and profile plugins
allowed-tools: Bash(claude plugin:*)
---

Run these, one after another, and report each result in one line:

1. `claude plugin marketplace update glue`
2. `claude plugin update glue-core@glue`
3. `claude plugin update glue-work@glue`
4. `claude plugin update glue-personal@glue`
5. `claude plugin update glue-starter@glue`

A plugin that isn't installed fails: report it as "not installed" and carry on.

Then show the installed versions with `claude plugin list`, and remind me to restart Claude Code so the new version loads. If the Claude app also uses these skills, list which skill folders changed so I can re-upload them.
