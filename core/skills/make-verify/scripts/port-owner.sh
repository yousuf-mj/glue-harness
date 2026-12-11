#!/usr/bin/env bash
# port-owner.sh <port> <pid-file>: checks that the pid saved in <pid-file> is the
# process listening on TCP <port> (spec 026). Uses lsof, or ss when lsof is missing.
# Exit 0: ok. Exit 1: another process, or nothing, listens. Exit 2: usage, or no lsof or ss.
set -u
usage(){ echo "port-owner: usage: port-owner.sh <port> <pid-file>" >&2; exit 2; }
[ "$#" -eq 2 ] || usage
port="$1"; file="$2"
[[ "$port" =~ ^[0-9]+$ ]] || usage
[ -s "$file" ] || usage
want="$(tr -d '[:space:]' < "$file")"
[[ "$want" =~ ^[0-9]+$ ]] || usage

if command -v lsof >/dev/null 2>&1; then
  pids="$(lsof -nP -iTCP:"$port" -sTCP:LISTEN -t 2>/dev/null | sort -un)"
elif command -v ss >/dev/null 2>&1; then
  lines="$(ss -ltnpH "sport = :$port" 2>/dev/null)"
  pids="$(printf '%s\n' "$lines" | grep -oE 'pid=[0-9]+' | cut -d= -f2 | sort -un)"
  # ss shows a listener without its pid when the process belongs to another user.
  [ -z "$pids" ] && [ -n "$lines" ] && pids="unknown"
else
  echo "port-owner: needs lsof or ss" >&2; exit 2
fi

if [ -z "$pids" ]; then
  echo "port-owner: nothing listens on port $port"; exit 1
fi
if printf '%s\n' "$pids" | grep -qx "$want"; then
  echo "port-owner: ok"; exit 0
fi
echo "port-owner: port $port is held by pid $(printf '%s\n' "$pids" | paste -sd, - | sed 's/,/, /g'), not $want"
exit 1
