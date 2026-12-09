#!/usr/bin/env bash
# Tests for spec 019 (redact-evidence.py, AC-19.9). Run: bash scripts/test_redact-evidence.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
r="$root/core/skills/make-verify/scripts/redact-evidence.py"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }

t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
mkdir -p "$t/skill" "$t/ev"
cat > "$t/skill/SKILL.md" <<'MD'
---
name: verify-x
description: x
---
# x
## Cloud setup
- `LONG_ENV`: a long value
- `SHORT_ENV`: a short value
- `DOT_A`: from .env
- `DOT_B`: from .env
- `DOT_C`: commented out
## Doctor
MD
cat > "$t/.env" <<'ENV'
# DOT_C=commentedvalue-9
export DOT_A="dotvalue-aaaa"
DOT_B='dotvalue-bbbb'
ENV
cat > "$t/ev/headers.txt" <<'X'
Authorization: Basic AAAAheaderAAAA
x-api-key: KEYVALUE12345
COOKIE: sid=cookievalue1
Set-Cookie: sid=setcookie99; Path=/
Accept: text/html
X
cat > "$t/ev/data.json" <<'X'
{"user":{"accessToken":"tok_abc123","count":5,"password":12345678,"author":"Jane Doe","Authors":["a"],"sessionId":"sess-777"}}
X
printf 'GET /cb?token=urlsecret99&page=2 HTTP/1.1\n' > "$t/ev/url.txt"
printf 'jwt eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.abcDEF_123-xyz end\n' > "$t/ev/jwt.txt"
printf 'sent Bearer bearersecret123 ok\n' > "$t/ev/bearer.txt"
printf 'long ENVLONG-8888 short abc4 dota dotvalue-aaaa dotb dotvalue-bbbb commented commentedvalue-9\n' > "$t/ev/env.txt"
printf '| feature | step | result | files |\nCookie: summarycookie1\n' > "$t/ev/summary.md"
printf '\x89PNG Bearer pngsecret123 \x00\xff' > "$t/ev/shot.png"
cp "$t/ev/shot.png" "$t/shot.orig"
cp -R "$t/ev" "$t/ev-copy"

run(){ (cd "$t" && LONG_ENV=ENVLONG-8888 SHORT_ENV=abc4 python3 "$r" "$@" 2>&1; echo "rc=$?"); }

# check-only on unredacted: exit 1, names patterns, never the value, rewrites nothing
out="$(run --check-only --skill-dir skill ev)"
check "T3 check-only unredacted exits 1" "$(echo "$out" | tail -1)" "rc=1"
check "T3 check-only prints no secret value" "$(echo "$out" | grep -cE 'KEYVALUE|tok_abc|urlsecret|bearersecret|ENVLONG|dotvalue|cookievalue|summarycookie')" "0"
check "T3 check-only names a pattern" "$(echo "$out" | grep -c 'headers.txt:1: header')" "1"
check "T3 check-only rewrites nothing" "$(diff -r "$t/ev" "$t/ev-copy" >/dev/null && echo same)" "same"

out="$(run --skill-dir skill ev)"
check "T3 redact exits 0" "$(echo "$out" | tail -1)" "rc=0"
check "T3 output has no secret values" "$(echo "$out" | grep -cE 'KEYVALUE|tok_abc|urlsecret|bearersecret|ENVLONG|dotvalue')" "0"
check "T3 header values" "$(cat "$t/ev/headers.txt")" "Authorization: [redacted]
x-api-key: [redacted]
COOKIE: [redacted]
Set-Cookie: [redacted]
Accept: text/html"
check "T3 json keys" "$(cat "$t/ev/data.json")" '{"user":{"accessToken":"[redacted]","count":5,"password":"[redacted]","author":"Jane Doe","Authors":["a"],"sessionId":"[redacted]"}}'
check "T3 json stays valid" "$(python3 -c 'import json,sys; json.load(open(sys.argv[1])); print("valid")' "$t/ev/data.json")" "valid"
check "T3 url param" "$(cat "$t/ev/url.txt")" "GET /cb?token=[redacted]&page=2 HTTP/1.1"
check "T3 jwt" "$(cat "$t/ev/jwt.txt")" "jwt [redacted] end"
check "T3 bearer" "$(cat "$t/ev/bearer.txt")" "sent Bearer [redacted] ok"
check "T3 env values (8+ redacted, 4 kept, .env quoting/export, comment ignored)" "$(cat "$t/ev/env.txt")" "long [redacted] short abc4 dota [redacted] dotb [redacted] commented commentedvalue-9"
check "T3 summary.md scanned" "$(sed -n 2p "$t/ev/summary.md")" "Cookie: [redacted]"
check "T3 png untouched" "$(cmp -s "$t/ev/shot.png" "$t/shot.orig" && echo same)" "same"

out="$(run --check-only --skill-dir skill ev)"
check "T3 redacted passes check-only" "$(echo "$out" | tail -1)" "rc=0"
out="$(run --skill-dir skill ev)"
check "T3 second run is idempotent" "$(echo "$out" | tail -1):$(cat "$t/ev/url.txt")" "rc=0:GET /cb?token=[redacted]&page=2 HTTP/1.1"

check "T3 missing folder exits 2" "$(run nonexistent)" "redact-evidence: cannot read nonexistent
rc=2"

# review fixes: undecodable file, .env.local override, symlink, trailing space, lowercase bearer
mkdir -p "$t/rv/ev" "$t/rv/out"
cat > "$t/rv/skill.md" <<'MD'
MD
mkdir -p "$t/rv/skill"; printf '## Cloud setup\n- `DB_PASSWORD`: db\n' > "$t/rv/skill/SKILL.md"
printf 'DB_PASSWORD=placeholder-dev\n' > "$t/rv/.env"
printf 'DB_PASSWORD=real-local-secret\n' > "$t/rv/.env.local"
printf 'log real-local-secret end\n' > "$t/rv/ev/env.txt"
printf 'Authorization: Bearer abcdef123456 \xe9\n' > "$t/rv/ev/latin.txt"
printf 'Cookie: [redacted] \n' > "$t/rv/ev/trail.txt"
printf 'auth bearer lowercasetok123 x\n' > "$t/rv/ev/lower.txt"
printf 'Cookie: outsidevalue\n' > "$t/rv/out/outside.txt"; ln -s ../out/outside.txt "$t/rv/ev/link.txt"
out="$( cd "$t/rv" && python3 "$r" --check-only --skill-dir skill ev 2>&1; echo "rc=$?")"
check "T3 check-only flags the undecodable file" "$(echo "$out" | grep -c 'latin.txt:1: header')" "1"
check "T3 check-only flags .env.local override" "$(echo "$out" | grep -c 'env.txt:1: env-value')" "1"
check "T3 trailing space on a redacted header is clean" "$(echo "$out" | grep -c 'trail.txt')" "0"
check "T3 lowercase bearer flagged" "$(echo "$out" | grep -c 'lower.txt:1: bearer')" "1"
out="$( cd "$t/rv" && python3 "$r" --skill-dir skill ev 2>&1; echo "rc=$?")"
check "T3 rewrite then clean" "$(echo "$out" | tail -1)" "rc=0"
check "T3 undecodable file rewritten, other bytes kept" "$(python3 -c 'print(open("'"$t"'/rv/ev/latin.txt","rb").read())')" "b'Authorization: [redacted]\\n'"
check "T3 .env.local value redacted" "$(cat "$t/rv/ev/env.txt")" "log [redacted] end"
check "T3 symlink target outside DIR untouched" "$(cat "$t/rv/out/outside.txt")" "Cookie: outsidevalue"
check "T3 leak check on all secrets" "$(cat "$t"/ev/*.txt "$t"/ev/*.json "$t"/ev/*.md | grep -cE 'AAAAheader|setcookie99|sess-777|eyJhbGci|cookievalue1|summarycookie|bearersecret|dotvalue|ENVLONG')" "0"

# 100-file folder under 2 seconds
mkdir "$t/big"
for i in $(seq 1 100); do printf 'Authorization: Bearer abc%s\n{"token":"v%s"}\nplain line\n' "$i" "$i" > "$t/big/f$i.txt"; done
s=$(python3 -c 'import time; print(time.time())')
run --skill-dir skill big >/dev/null
e=$(python3 -c 'import time; print(time.time())')
check "T3 100 files under 2 s" "$(python3 -c "print('fast' if $e-$s < 2 else 'slow')")" "fast"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
