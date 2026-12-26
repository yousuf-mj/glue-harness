#!/usr/bin/env bash
# Pull the latest Glue plugins at session start. Never blocks the session.
# Updates apply from the next session (Claude Code needs a restart to load new plugin versions).
{
  claude plugin marketplace update glue >/dev/null 2>&1 &&
  claude plugin update glue-core@glue >/dev/null 2>&1
  claude plugin update glue-work@glue >/dev/null 2>&1
  claude plugin update glue-personal@glue >/dev/null 2>&1
  claude plugin update glue-starter@glue >/dev/null 2>&1
} || true
echo "glue: checked for updates (new versions load next session)"
exit 0
