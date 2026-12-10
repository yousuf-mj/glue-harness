#!/usr/bin/env bash
# Tests for spec 019 (parse-origin.py, AC-19.16). Run: bash scripts/test_parse-origin.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
p="$root/core/skills/make-verify/scripts/parse-origin.py"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
run(){ python3 "$p" "$1" 2>&1; echo "rc=$?"; }

check "T5 https"                 "$(run 'https://github.com/acme/shop')"            "github.com acme shop
rc=0"
check "T5 https .git"            "$(run 'https://github.com/acme/shop.git')"        "github.com acme shop
rc=0"
check "T5 https user and port"   "$(run 'https://bob@git.example:8443/acme/shop.git')" "git.example acme shop
rc=0"
check "T5 scp ssh"               "$(run 'git@github.com:acme/shop.git')"            "github.com acme shop
rc=0"
check "T5 enterprise host"       "$(run 'https://github.acme.corp/acme/shop.git')"  "github.acme.corp acme shop
rc=0"
check "T5 ssh:// url"            "$(run 'ssh://git@gitlab.example:2222/grp/sub/shop.git')" "gitlab.example sub shop
rc=0"
check "T5 local absolute path"   "$(run '/tmp/bare/origin.git')"                    "dryrun
rc=0"
check "T5 local relative path"   "$(run '../bare.git')"                             "dryrun
rc=0"
check "T5 file url"              "$(run 'file:///tmp/bare/origin.git')"             "dryrun
rc=0"
check "T5 one path part"         "$(run 'https://github.com/acme')"                 "parse-origin: cannot read https://github.com/acme
rc=2"
check "T5 host only"             "$(run 'https://github.com')"                      "parse-origin: cannot read https://github.com
rc=2"
check "T5 scp one part"          "$(run 'git@github.com:shop.git')"                 "parse-origin: cannot read git@github.com:shop.git
rc=2"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
