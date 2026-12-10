#!/usr/bin/env bash
# Tests for spec 026 (port-owner.sh, AC-26.1). Run: bash scripts/test_port-owner.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
po="$root/core/skills/make-verify/scripts/port-owner.sh"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
freeport(){ python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()'; }
t="$(mktemp -d)"
port="$(freeport)"
(cd "$t" && exec python3 -m http.server "$port" --bind 127.0.0.1 >/dev/null 2>&1) &
pid=$!
trap 'kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; rm -rf "$t"' EXIT
for _ in $(seq 1 50); do curl -s "127.0.0.1:$port/" >/dev/null 2>&1 && break; sleep 0.1; done
echo "$pid" > "$t/pid"
echo "$$" > "$t/other"
usage="port-owner: usage: port-owner.sh <port> <pid-file>"

check "AC-26.1 executable" "$(test -x "$po" && echo yes || echo no)" "yes"
check "AC-26.1 owning pid: ok, exit 0" "$("$po" "$port" "$t/pid" 2>&1; echo "rc=$?")" "port-owner: ok
rc=0"
check "AC-26.1 another pid holds the port: exit 1" "$("$po" "$port" "$t/other" 2>&1; echo "rc=$?")" "port-owner: port $port is held by pid $pid, not $$
rc=1"
free="$(freeport)"
check "AC-26.1 nothing listens: exit 1" "$("$po" "$free" "$t/pid" 2>&1; echo "rc=$?")" "port-owner: nothing listens on port $free
rc=1"
check "AC-26.1 no arguments: usage, exit 2" "$("$po" 2>&1; echo "rc=$?")" "$usage
rc=2"
check "AC-26.1 port abc: usage, exit 2" "$("$po" abc "$t/pid" 2>&1; echo "rc=$?")" "$usage
rc=2"
check "AC-26.1 missing pid file: usage, exit 2" "$("$po" "$port" "$t/nope" 2>&1; echo "rc=$?")" "$usage
rc=2"
: > "$t/empty"; echo '.*' > "$t/junk"
# Extra cases: AC-26.1 names an empty pid file; a pid file that isn't a number would match any pid as a pattern.
check "AC-26.1 empty pid file: usage, exit 2" "$("$po" "$port" "$t/empty" 2>&1; echo "rc=$?")" "$usage
rc=2"
check "AC-26.1 pid file that isn't a number: usage, exit 2" "$("$po" "$port" "$t/junk" 2>&1; echo "rc=$?")" "$usage
rc=2"

# Exact match only (spec decision): a pid file holding a prefix of the owning pid is not the owner.
short="${pid%?}"; echo "$short" > "$t/prefix"
check "AC-26.1 prefix of the owning pid: exit 1" "$("$po" "$port" "$t/prefix" 2>&1; echo "rc=$?")" "port-owner: port $port is held by pid $pid, not $short
rc=1"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
