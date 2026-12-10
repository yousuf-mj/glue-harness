#!/usr/bin/env bash
# Tests for specs 019 and 020 (sample web app, AC-19.14, AC-20.7). Run: bash scripts/test_sample-web.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
app="$root/tests/fixtures/sample-web"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
data="$(mktemp -d)"
port="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
(cd "$app" && PORT="$port" DATA_DIR="$data" node server.js >"$data/log" 2>&1) &
pid=$!
cleanup(){ kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; rm -rf "$data"; }
trap cleanup EXIT
for _ in $(seq 1 50); do curl -s "localhost:$port/health" >/dev/null 2>&1 && break; sleep 0.1; done
u="localhost:$port"
code(){ curl -s -o /dev/null -w '%{http_code}' "$@"; }

check "T4 /health 200 ok" "$(code "$u/health"):$(curl -s "$u/health")" "200:ok"
home="$(curl -s "$u/")"
check "T4 / heading" "$(echo "$home" | grep -c '<h1>Sample shop</h1>')" "1"
check "T4 / status line starts at 0" "$(echo "$home" | grep -c '<p role="status">Basket: 0</p>')" "1"
check "T4 / lists Tea and Coffee" "$(echo "$home" | grep -o -E 'Tea|Coffee' | wc -l | tr -d ' ')" "2"
check "T4 / has Add to basket buttons" "$(echo "$home" | grep -o 'Add to basket' | wc -l | tr -d ' ')" "2"
check "T4 / not signed in" "$(echo "$home" | grep -c 'Signed in as')" "0"
login="$(curl -s "$u/login")"
check "T4 /login fields" "$(echo "$login" | grep -o -E 'Email|Password' | wc -l | tr -d ' ')" "2"
check "T4 /login button" "$(echo "$login" | grep -c 'Sign in')" "1"
bad="$(curl -s -w '|%{http_code}' -d 'email=demo@example.test&password=nope' "$u/login")"
check "T4 bad login 401 and text" "$(echo "$bad" | grep -c 'Wrong email or password.*|401')" "1"
jar="$data/jar"
good="$(curl -s -o /dev/null -D - -c "$jar" -d 'email=demo@example.test&password=demo-pass' "$u/login")"
check "T4 good login 303 to /" "$(echo "$good" | head -1 | tr -d '\r' | cut -d' ' -f2):$(echo "$good" | grep -i '^location:' | tr -d '\r' | cut -d' ' -f2)" "303:/"
check "T4 good login sets sid" "$(echo "$good" | grep -ci '^set-cookie: sid=')" "1"
check "T4 add without sid 303 to /login" "$(curl -s -o /dev/null -D - -d 'item=tea' "$u/basket/add" | grep -i '^location:' | tr -d '\r' | cut -d' ' -f2)" "/login"
check "T4 add with a bad sid 303 to /login" "$(curl -s -o /dev/null -D - -b 'sid=bogus' -d 'item=tea' "$u/basket/add" | grep -i '^location:' | tr -d '\r' | cut -d' ' -f2)" "/login"
check "T4 add with sid 303 to /" "$(code -b "$jar" -d 'item=tea' "$u/basket/add")" "303"
check "T4 unknown item 422" "$(curl -s -w '|%{http_code}' -b "$jar" -d 'item=milk' "$u/basket/add")" "Unknown item|422"
signed="$(curl -s -b "$jar" "$u/")"
check "T4 signed in shows account" "$(echo "$signed" | grep -c 'Signed in as demo@example.test')" "1"
check "T4 basket count is 1" "$(echo "$signed" | grep -c '<p role="status">Basket: 1</p>')" "1"
check "T4 basket.json written in DATA_DIR" "$(test -f "$data/basket.json" && echo yes)" "yes"
check "T4 unknown route 404" "$(code "$u/nope")" "404"

# --- spec 020, C6: the API (T3, AC-20.7) ---
j(){ curl -s -w '|%{http_code}' -H 'Content-Type: application/json' "$@"; }
check "T3 login wrong password 401" "$(j -d '{"email":"demo@example.test","password":"nope"}' "$u/api/login")" '{"error":"unauthorised"}|401'
check "T3 login bad json 401" "$(j -d 'not json' "$u/api/login")" '{"error":"unauthorised"}|401'
resp="$(j -d '{"email":"demo@example.test","password":"demo-pass"}' "$u/api/login")"
check "T3 login ok is 200 with a hex token" "$(echo "$resp" | grep -c -E '^\{"token":"[0-9a-f]+"\}\|200$')" "1"
tok="$(echo "$resp" | sed -E 's/^\{"token":"([0-9a-f]+)"\}.*/\1/')"
check "T3 items" "$(j "$u/api/items")" '[{"id":"tea","name":"Tea"},{"id":"coffee","name":"Coffee"}]|200'
old="$(curl -s -o /dev/null -D - "$u/api/old-items")"
check "T3 old-items 301 to /api/items" "$(echo "$old" | head -1 | tr -d '\r' | cut -d' ' -f2):$(echo "$old" | grep -i '^location:' | tr -d '\r' | cut -d' ' -f2)" "301:/api/items"
check "T3 basket without token 401" "$(j "$u/api/basket")" '{"error":"unauthorised"}|401'
check "T3 basket with bad token 401" "$(j -H 'Authorization: Bearer bogus' "$u/api/basket")" '{"error":"unauthorised"}|401'
check "T3 add without token 401" "$(j -d '{"item":"tea"}' "$u/api/basket")" '{"error":"unauthorised"}|401'
auth="Authorization: Bearer $tok"
check "T3 basket count matches the web page (1)" "$(j -H "$auth" "$u/api/basket")" '{"count":1,"items":["tea"]}|200'
check "T3 add tea 201 count 2" "$(j -H "$auth" -d '{"item":"tea"}' "$u/api/basket")" '{"count":2}|201'
check "T3 add unknown 422" "$(j -H "$auth" -d '{"item":"milk"}' "$u/api/basket")" '{"error":"unknown item"}|422'
check "T3 add bad json 422" "$(j -H "$auth" -d 'oops' "$u/api/basket")" '{"error":"unknown item"}|422'
check "T3 add with a non-string item 422" "$(j -H "$auth" -d '{"item":["tea"]}' "$u/api/basket")" '{"error":"unknown item"}|422'
check "T3 basket after add lists both" "$(j -H "$auth" "$u/api/basket")" '{"count":2,"items":["tea","tea"]}|200'
check "T3 web page shows the API count" "$(curl -s -b "$jar" "$u/" | grep -c '<p role="status">Basket: 2</p>')" "1"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
