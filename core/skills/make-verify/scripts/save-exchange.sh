#!/usr/bin/env bash
# Save one HTTP request and its response as redacted-ready text evidence (spec 020, C2, C3).
# Usage: save-exchange.sh <feature-id> <step> <METHOD> <URL> [--header 'Name: value']... [--data <body>]
# Writes .verify-evidence/<feature-id>-<step>.txt under the git top level and prints only the
# final status code. Exit 0 if curl succeeded (whatever the status), 1 if curl failed, 2 on bad
# arguments. Needs bash and curl. Never prints headers or bodies.
set -u
usage(){ echo "save-exchange: usage: <feature-id> <step> <METHOD> <URL> [--header …] [--data …]" >&2; exit 2; }
[ $# -ge 4 ] || usage
fid="$1"; step="$2"; method="$3"; url="$4"; shift 4
headers=(); body=""; has_body=0
while [ $# -gt 0 ]; do
  case "$1" in
    --header) [ $# -ge 2 ] || usage; headers+=("$2"); shift 2 ;;
    --data) [ $# -ge 2 ] || usage; body="$2"; has_body=1; shift 2 ;;
    *) usage ;;
  esac
done
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
args=(-sS -L --max-time 30 -X "$method" "$url")
for h in "${headers[@]+"${headers[@]}"}"; do args+=(-H "$h"); done
[ "$has_body" -eq 1 ] && args+=(--data-binary "$body")
args+=(-D "$tmp/head" -o "$tmp/body")
curl "${args[@]}" || exit 1
top="$(git rev-parse --show-toplevel 2>/dev/null)" || top="$PWD"
dir="$top/.verify-evidence"
mkdir -p "$dir"
# last header block: earlier ones (redirects, 100 Continue) are dropped
block="$(tr -d '\r' < "$tmp/head" | awk 'BEGIN{RS="";ORS="\n\n"} {b=$0} END{printf "%s", b}')"
status_line="$(printf '%s\n' "$block" | head -n 1)"
status="$(printf '%s' "$status_line" | awk '{print $2}')"
reason="$(printf '%s' "$status_line" | awk '{ $1=""; $2=""; sub(/^  */,""); print }')"
{
  printf '# Request\n%s %s\n' "$method" "$url"
  for h in "${headers[@]+"${headers[@]}"}"; do printf '%s\n' "$h"; done
  printf '\n'
  [ "$has_body" -eq 1 ] && [ -n "$body" ] && printf '%s\n' "$body"
  printf '\n# Response\n'
  if [ -n "$reason" ]; then printf '%s %s\n' "$status" "$reason"; else printf '%s\n' "$status"; fi
  printf '%s\n' "$block" | tail -n +2 | sed '/^$/d'
  printf '\n'
  cat "$tmp/body"
} > "$dir/$fid-$step.txt"
printf '%s\n' "$status"
