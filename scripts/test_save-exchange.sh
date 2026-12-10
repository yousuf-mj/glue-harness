#!/usr/bin/env bash
# Tests for spec 020 (save-exchange.sh, AC-20.3, AC-20.6). Run: bash scripts/test_save-exchange.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
sx="$root/core/skills/make-verify/scripts/save-exchange.sh"
red="$root/core/skills/make-verify/scripts/redact-evidence.py"
app="$root/tests/fixtures/sample-web"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
t="$(mktemp -d)"
repo="$t/repo"; mkdir -p "$repo/sub"; git -C "$repo" init -q
port="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
(cd "$app" && PORT="$port" DATA_DIR="$t/data" node server.js >"$t/log" 2>&1) &
pid=$!
trap 'kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; rm -rf "$t"' EXIT
for _ in $(seq 1 50); do curl -s "localhost:$port/health" >/dev/null 2>&1 && break; sleep 0.1; done
u="http://localhost:$port"
ev="$repo/.verify-evidence"
run(){ (cd "$repo/sub" && "$sx" "$@"); }   # run from a sub folder: evidence goes under the git top level

# usage and exit 2
check "T2 no arguments: usage, exit 2" "$(run 2>&1; echo "rc=$?")" "save-exchange: usage: <feature-id> <step> <METHOD> <URL> [--header …] [--data …]
rc=2"
check "T2 three arguments: exit 2" "$(run f 1 GET 2>&1 >/dev/null; echo "rc=$?")" "save-exchange: usage: <feature-id> <step> <METHOD> <URL> [--header …] [--data …]
rc=2"
check "T2 --header without a value: exit 2" "$(run f 1 GET "$u/api/items" --header >/dev/null 2>&1; echo "rc=$?")" "rc=2"
check "T2 no folder made on a usage error" "$(test -d "$ev" && echo yes || echo no)" "no"

# real exchanges against the sample app
out="$(run api-login 1 POST "$u/api/login" --header 'Content-Type: application/json' --data '{"email":"demo@example.test","password":"demo-pass"}' 2>&1; echo "rc=$?")"
check "T2 login: stdout is only the status, exit 0" "$out" "200
rc=0"
f="$ev/api-login-1.txt"
check "T2 login: folder under the git top level" "$(test -f "$f" && echo yes)" "yes"
check "T2 login: request part" "$(sed -n '1,/^# Response$/p' "$f")" "# Request
POST $u/api/login
Content-Type: application/json

{\"email\":\"demo@example.test\",\"password\":\"demo-pass\"}

# Response"
check "T2 login: response status line has the reason" "$(sed -n '/^# Response$/{n;p;}' "$f")" "200 OK"
check "T2 login: response body is the token JSON" "$(tail -1 "$f" | grep -c -E '^\{"token":"[0-9a-f]+"\}$')" "1"
tok="$(tail -1 "$f" | sed -E 's/.*"token":"([0-9a-f]+)".*/\1/')"
check "T2 nothing from the exchange reached the terminal" "$(echo "$out" | grep -c "$tok")" "0"

out="$(run api-basket 1 POST "$u/api/basket" --header "Authorization: Bearer $tok" --header 'Content-Type: application/json' --data '{"item":"tea"}')"
check "T2 basket add prints 201" "$out" "201"
check "T2 basket add: both request headers kept, in order" "$(sed -n '2,4p' "$ev/api-basket-1.txt")" "POST $u/api/basket
Authorization: Bearer $tok
Content-Type: application/json"
check "T2 unexpected status still exits 0" "$(run api-nope 1 GET "$u/api/nope" >/dev/null; echo "rc=$?")" "rc=0"
check "T2 404 is printed" "$(run api-nope 2 GET "$u/api/nope")" "404"
check "T2 no data: request body slot is empty" "$(sed -n '1,/^# Response$/p' "$ev/api-nope-2.txt")" "# Request
GET $u/api/nope


# Response"

# a redirect leaves only the final response
out="$(run api-old 1 GET "$u/api/old-items")"
check "T2 redirect: prints the final status" "$out" "200"
check "T2 redirect: request names the first URL" "$(sed -n 2p "$ev/api-old-1.txt")" "GET $u/api/old-items"
check "T2 redirect: no 301 or Location in the file" "$(grep -c -i -E '^(301|location:)' "$ev/api-old-1.txt")" "0"
check "T2 redirect: final body" "$(tail -1 "$ev/api-old-1.txt")" '[{"id":"tea","name":"Tea"},{"id":"coffee","name":"Coffee"}]'

# curl fails: exit 1, no file
out="$(run api-down 1 GET "http://127.0.0.1:1/x" 2>/dev/null; echo "rc=$?")"
check "T2 connection refused: nothing on stdout, exit 1" "$out" "rc=1"
check "T2 connection refused: no file" "$(test -e "$ev/api-down-1.txt" && echo yes || echo no)" "no"
check "T2 connection refused: curl's error goes to stderr" "$(run api-down 1 GET "http://127.0.0.1:1/x" 2>&1 >/dev/null | grep -c -i 'curl')" "1"

# redaction cleans the token and the bearer header (AC-20.6)
check "T2 file holds the token before redaction" "$(grep -c "$tok" "$ev/api-login-1.txt")" "1"
(cd "$repo" && python3 "$red" .verify-evidence >/dev/null 2>&1); r1=$?
check "T2 redaction exits 0" "$r1" "0"
check "T2 token gone from every file" "$(grep -r -c "$tok" "$ev" | grep -v ':0$' | wc -l | tr -d ' ')" "0"
check "T2 the Authorization header is marked" "$(grep -c '^Authorization: \[redacted\]$' "$ev/api-basket-1.txt")" "1"
(cd "$repo" && python3 "$red" --check-only .verify-evidence >/dev/null 2>&1)
check "T2 --check-only then exits 0" "$?" "0"

# stub curl: HTTP/2 with no reason phrase, a 100 Continue block first, and the exact flags
stub="$t/stub"; mkdir "$stub"
cat > "$stub/curl" <<'STUB'
#!/bin/sh
: > "$STUB_LOG"
for a in "$@"; do printf '%s\n' "$a" >> "$STUB_LOG"; done
while [ $# -gt 0 ]; do case "$1" in -D) shift; d="$1";; -o) shift; o="$1";; esac; shift; done
printf 'HTTP/1.1 100 Continue\r\n\r\nHTTP/2 204\r\nx-a: b\r\nx-c: d\r\n\r\n' > "$d"
printf 'body-text' > "$o"
STUB
chmod +x "$stub/curl"
out="$(cd "$repo/sub" && STUB_LOG="$t/args" PATH="$stub:$PATH" "$sx" h2 1 PUT http://x.test/y --header 'A: b' --header 'C: d' --data 'payload' 2>&1; echo "rc=$?")"
check "T2 stub: no reason phrase, prints 204" "$out" "204
rc=0"
check "T2 stub: file is exact" "$(cat "$ev/h2-1.txt"; echo END)" "# Request
PUT http://x.test/y
A: b
C: d

payload

# Response
204
x-a: b
x-c: d

body-textEND"
args="$(tr '\n' ' ' < "$t/args")"
check "T2 stub: fixed flags then method and URL" "$(echo "$args" | cut -d" " -f1-7)" "-sS -L --max-time 30 -X PUT http://x.test/y"
check "T2 stub: each header is -H" "$(echo "$args" | grep -c -- '-H A: b -H C: d ')" "1"
check "T2 stub: body goes by --data-binary" "$(echo "$args" | grep -c -- '--data-binary payload ')" "1"
check "T2 stub: -D and -o used" "$(echo "$args" | grep -c -E -- '-D \S+ -o \S+')" "1"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
