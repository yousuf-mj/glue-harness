#!/usr/bin/env bash
# Tests for specs 019 and 020 (check-verify-skill.py, AC-19.7, AC-19.8, AC-20.2, AC-20.4). Run: bash scripts/test_check-verify-skill.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
c="$root/core/skills/make-verify/scripts/check-verify-skill.py"
good="$root/tests/fixtures/verify-skills/good/verify-demo"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
n=0
# fresh copy of the good skill in its own folder; prints the path
fresh(){ local w; w="$(mktemp -d "$t/w.XXXXXX")"; cp -R "$good" "$w/verify-demo"; echo "$w/verify-demo"; }
run(){ python3 "$c" "$@" 2>&1; echo "rc=$?"; }
# problems with the temp prefix removed
norm(){ sed "s|$t/w\.[A-Za-z0-9]*/||g"; }

d="$(fresh)"
check "T2 good skill is ok" "$(run --skip-glob-check "$d")" "check-verify-skill: ok
rc=0"
check "T2 missing folder exits 2" "$(run "$t/nope")" "check-verify-skill: cannot read $t/nope
rc=2"

# name does not match folder
d="$(fresh)"; w="$(dirname "$d")"; mv "$d" "$w/verify-other"
check "T2 name does not match folder" "$(run --skip-glob-check "$w/verify-other" | norm)" "verify-other/SKILL.md:2: name does not match folder
rc=1"

# frontmatter parity with check-frontmatter.py (problem text after 'file:line: ')
fm(){ # $1 = description line, or "-" for none
  d="$(fresh)"
  python3 - "$d/SKILL.md" "$1" <<'PY'
import sys,re
p,desc=sys.argv[1:3]
t=open(p).read()
body=t.split("---\n",2)[2]
head="---\nname: verify-demo\n"+("" if desc=="-" else "description: %s\n"%desc)+"---\n"
open(p,"w").write(head+body)
PY
  echo "$d"
}
for desc in 'Does a thing: well.' '"Use on add <name>."' '-' "'unclosed"; do
  d="$(fm "$desc")"
  mine="$(python3 "$c" --skip-glob-check "$d" | head -1 | sed 's/^[^:]*:[0-9]*: //')"
  theirs="$(cd "$(dirname "$d")" && python3 "$root/scripts/check-frontmatter.py" verify-demo | head -1 | sed 's/^[^:]*:[0-9]*: //')"
  check "T2 frontmatter parity: $desc" "$mine" "$theirs"
done

# header lines
d="$(fresh)"; grep -v '^Surface: web$' "$d/SKILL.md" > "$d/x" && mv "$d/x" "$d/SKILL.md"
check "T2 missing Surface line" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:6: missing or malformed line: Surface
rc=1"
d="$(fresh)"; sed -i.bak 's/^Parallel runs: no (.*$/Parallel runs: maybe/' "$d/SKILL.md"; rm "$d/SKILL.md.bak"
check "T2 malformed Parallel runs" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:10: missing or malformed line: Parallel runs
rc=1"
d="$(fresh)"; sed -i.bak 's/^Covers: .*$/Covers:/' "$d/SKILL.md"; rm "$d/SKILL.md.bak"
check "T2 empty Covers" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:9: missing or malformed line: Covers
rc=1"

# glob check, inside a git repo
r="$t/repo"; mkdir -p "$r/.claude/skills"; git -C "$r" init -q; : > "$r/server.js"; mkdir "$r/lib"; : > "$r/lib/a.js"
cp -R "$good" "$r/.claude/skills/verify-demo"
sed -i.bak 's/^Covers: .*$/Covers: *.js, nothing\/*.md, lib\/*/' "$r/.claude/skills/verify-demo/SKILL.md"; rm "$r/.claude/skills/verify-demo/SKILL.md.bak"
git -C "$r" add -A && git -C "$r" -c user.name=t -c user.email=t@t commit -qm init
check "T2 glob that matches nothing" "$(run "$r/.claude/skills/verify-demo" | sed "s|$r/||")" ".claude/skills/verify-demo/SKILL.md:9: glob matches no tracked file: nothing/*.md
rc=1"
check "T2 --skip-glob-check skips it" "$(run --skip-glob-check "$r/.claude/skills/verify-demo")" "check-verify-skill: ok
rc=0"
sed -i.bak 's/^Covers: .*$/Covers: lib\/*, **\/a.js/' "$r/.claude/skills/verify-demo/SKILL.md"; rm "$r/.claude/skills/verify-demo/SKILL.md.bak"
check "T2 star crosses folders" "$(run "$r/.claude/skills/verify-demo")" "check-verify-skill: ok
rc=0"

# missing and misordered sections
d="$(fresh)"; grep -v '^## Doctor$' "$d/SKILL.md" > "$d/x" && mv "$d/x" "$d/SKILL.md"
check "T2 missing section" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:1: missing section: ## Doctor
rc=1"
d="$(fresh)"; sed -i.bak 's/^## Cleanup$/## Tidy/' "$d/SKILL.md"; rm "$d/SKILL.md.bak"
check "T2 renamed section" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:1: missing section: ## Cleanup
rc=1"
d="$(fresh)"; python3 - "$d/SKILL.md" <<'PY'
import sys,re
p=sys.argv[1]; t=open(p).read()
a=t.index("## Launch"); b=t.index("## Cloud setup")
launch=t[a:b]; t=t[:a]+t[b:]
i=t.index("## Doctor"); t=t[:i]+launch+t[i:]
open(p,"w").write(t)
PY
check "T2 out-of-order section" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:1: missing section: ## Cloud setup
rc=1"

# scripts
d="$(fresh)"; chmod -x "$d/scripts/redact-evidence.py"
check "T2 script not executable" "$(run --skip-glob-check "$d" | norm)" "verify-demo/scripts/redact-evidence.py:1: script missing or not executable: scripts/redact-evidence.py
rc=1"
d="$(fresh)"; rm "$d/scripts/redact-evidence.py"
check "T2 script missing" "$(run --skip-glob-check "$d" | norm)" "verify-demo/scripts/redact-evidence.py:1: script missing or not executable: scripts/redact-evidence.py
rc=1"
d="$(fresh)"; printf '#!/bin/sh\n' > "$d/scripts/other.sh"
check "T2 another script not executable" "$(run --skip-glob-check "$d" | norm)" "verify-demo/scripts/other.sh:1: script missing or not executable: scripts/other.sh
rc=1"

# feature files
d="$(fresh)"; grep -v '^## Gotchas$' "$d/features/basket.md" > "$d/x" && mv "$d/x" "$d/features/basket.md"
check "T2 feature file missing an H2" "$(run --skip-glob-check "$d" | norm)" "verify-demo/features/basket.md:1: feature file problem: features/basket.md
rc=1"
d="$(fresh)"; cp "$d/features/basket.md" "$d/features/orphan.md"
check "T2 feature file not in index" "$(run --skip-glob-check "$d" | norm)" "verify-demo/features/orphan.md:1: feature file problem: features/orphan.md
rc=1"
d="$(fresh)"; printf -- '- [ghost](ghost.md): not there\n' >> "$d/features/README.md"
check "T2 index lists a missing file" "$(run --skip-glob-check "$d" | norm)" "verify-demo/features/README.md:1: feature file problem: features/ghost.md
rc=1"
d="$(fresh)"; mv "$d/features/basket.md" "$d/features/Bad_Name.md"
check "T2 bad feature id" "$(run --skip-glob-check "$d" | norm | grep Bad_Name)" "verify-demo/features/Bad_Name.md:1: feature file problem: features/Bad_Name.md"

# placeholders
d="$(fresh)"; printf '\nOpen http://localhost:<port> to see it.\n' >> "$d/SKILL.md"
check "T2 angle placeholder in prose" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:51: placeholder: <port>
rc=1"
d="$(fresh)"; printf '\nTODO write this.\n' >> "$d/features/basket.md"
check "T2 TODO" "$(run --skip-glob-check "$d" | norm)" "verify-demo/features/basket.md:22: placeholder: TODO
rc=1"
d="$(fresh)"; printf '\n```\nTBD here\n```\n' >> "$d/SKILL.md"
check "T2 TBD inside a code block" "$(run --skip-glob-check "$d" | norm | sed 's/:[0-9]*:/:N:/')" "verify-demo/SKILL.md:N: placeholder: TBD
rc=1"
d="$(fresh)"; printf '\nTODOS and a <b> in `<b>` are different.\n' >> "$d/SKILL.md"
check "T2 TODOS is not TODO; code span allowed; bare tag rejected" "$(run --skip-glob-check "$d" | norm | sed 's/:[0-9]*:/:N:/')" "verify-demo/SKILL.md:N: placeholder: <b>
rc=1"

# C1: the make-verify description has no angle brackets and no ': '
desc="$(sed -n 's/^description: //p' "$root/core/skills/make-verify/SKILL.md" | tr -d '"')"
check "T2 make-verify description has no ': ', '<' or '>'" "$(printf '%s' "$desc" | grep -c -E ': |<|>')" "0"
# a non-UTF-8 feature file does not crash the checker
d="$(fresh)"; printf '# Bad\n\xe9\n' > "$d/features/bin.md"
out="$(run --skip-glob-check "$d" | norm)"
check "T2 non-UTF-8 feature file is reported, no traceback" "$(echo "$out" | grep -c Traceback):$(echo "$out" | grep -c 'features/bin.md')" "0:1"

# 100-file skill folder under 2 seconds
d="$(fresh)"
for i in $(seq 1 100); do
  printf -- '- [f%03d](f%03d.md): feature %s\n' "$i" "$i" "$i" >> "$d/features/README.md"
  sed 's/^# Basket/# F/' "$d/features/basket.md" > "$d/features/f$(printf %03d "$i").md"
done
s=$(python3 -c 'import time; print(time.time())')
out="$(run --skip-glob-check "$d")"
e=$(python3 -c 'import time; print(time.time())')
check "T2 100 features still ok" "$out" "check-verify-skill: ok
rc=0"
check "T2 100 files under 2 s" "$(python3 -c "print('fast' if $e-$s < 2 else 'slow')")" "fast"

# --- spec 020, C5 (T1, AC-20.4, AC-20.2) ---
fx="$root/tests/fixtures/verify-skills"
fresh2(){ local w; w="$(mktemp -d "$t/w.XXXXXX")"; cp -R "$fx/$1/verify-demo" "$w/verify-demo"; echo "$w/verify-demo"; }
d="$(fresh2 good-service)"
check "T1 good service-only skill is ok (no package.json needed)" "$(run --skip-glob-check "$d"; test -e "$d/scripts/package.json" && echo has-package)" "check-verify-skill: ok
rc=0"
d="$(fresh2 good-both)"
check "T1 good both-surface skill is ok" "$(run --skip-glob-check "$d")" "check-verify-skill: ok
rc=0"
d="$(fresh)"; sed -i.bak 's/^Surface: web$/Surface: cli/' "$d/SKILL.md"; rm "$d/SKILL.md.bak"
check "T1 Surface outside the three values" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:8: missing or malformed line: Surface
rc=1"
d="$(fresh2 good-service)"; sed -i.bak 's/^Surface: service$/Surface: web + service/' "$d/SKILL.md"; rm "$d/SKILL.md.bak"
check "T1 Surface with spaces is malformed" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:8: missing or malformed line: Surface
rc=1"
# both-surface subsections
d="$(fresh2 good-both)"; python3 - "$d/SKILL.md" <<'PY'
import sys
p=sys.argv[1]; t=open(p).read()
a=t.index("## Evidence"); b=t.index("## Cleanup")
ev=t[a:b].replace("### Service","**Service**")
open(p,"w").write(t[:a]+ev+t[b:])
PY
check "T1 Evidence has no ### Service" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:1: missing subsection: Evidence / Service
rc=1"
d="$(fresh2 good-both)"; python3 - "$d/SKILL.md" <<'PY'
import sys
p=sys.argv[1]; t=open(p).read()
a=t.index("## Drive"); b=t.index("## Evidence")
dr=t[a:b].replace("### Web","**Web**")
open(p,"w").write(t[:a]+dr+t[b:])
PY
check "T1 Drive has no ### Web" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:1: missing subsection: Drive / Web
rc=1"
d="$(fresh2 good-both)"; python3 - "$d/SKILL.md" <<'PY'
import sys
p=sys.argv[1]; t=open(p).read()
a=t.index("## Drive"); b=t.index("## Evidence")
dr=t[a:b].replace("### Web","### TMP").replace("### Service","### Web").replace("### TMP","### Service")
open(p,"w").write(t[:a]+dr+t[b:])
PY
check "T1 Drive has Service before Web" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:1: missing subsection: Drive / Service
rc=1"
d="$(fresh2 good-both)"; python3 - "$d/SKILL.md" <<'PY'
import sys
p=sys.argv[1]; t=open(p).read()
t=t.replace("### Web","**Web**").replace("### Service","**Service**")
open(p,"w").write(t)
PY
check "T1 both headings gone in both sections: four problems, in order" "$(run --skip-glob-check "$d" | norm)" "verify-demo/SKILL.md:1: missing subsection: Drive / Web
verify-demo/SKILL.md:1: missing subsection: Drive / Service
verify-demo/SKILL.md:1: missing subsection: Evidence / Web
verify-demo/SKILL.md:1: missing subsection: Evidence / Service
rc=1"
d="$(fresh2 good-both)"; sed -i.bak 's/^Surface: web+service$/Surface: web/' "$d/SKILL.md"; rm "$d/SKILL.md.bak"
check "T1 a web skill with subsections is not rejected for them" "$(run --skip-glob-check "$d")" "check-verify-skill: ok
rc=0"
# service-only: no ### Web anywhere
d="$(fresh2 good-service)"; printf '\n### Web\nBrowser steps.\n' >> "$d/SKILL.md"
check "T1 service-only skill with a ### Web heading" "$(run --skip-glob-check "$d" | norm | sed 's/:[0-9]*:/:N:/')" "verify-demo/SKILL.md:N: unexpected subsection: Web
rc=1"
d="$(fresh2 good-service)"; printf '\n```\n### Web\n```\n' >> "$d/SKILL.md"
check "T1 ### Web inside a code block is allowed" "$(run --skip-glob-check "$d")" "check-verify-skill: ok
rc=0"
# save-exchange.sh
for k in good-service good-both; do
  d="$(fresh2 $k)"; rm "$d/scripts/save-exchange.sh"
  check "T1 $k: save-exchange.sh missing" "$(run --skip-glob-check "$d" | norm)" "verify-demo/scripts/save-exchange.sh:1: script missing or not executable: scripts/save-exchange.sh
rc=1"
  d="$(fresh2 $k)"; chmod -x "$d/scripts/save-exchange.sh"
  check "T1 $k: save-exchange.sh not executable" "$(run --skip-glob-check "$d" | norm)" "verify-demo/scripts/save-exchange.sh:1: script missing or not executable: scripts/save-exchange.sh
rc=1"
done
d="$(fresh)"
check "T1 a web skill needs no save-exchange.sh" "$(run --skip-glob-check "$d"; test -e "$d/scripts/save-exchange.sh" && echo has-it)" "check-verify-skill: ok
rc=0"

# --- spec 021, C1 (T1, AC-21.1): --match ---
m="$t/match"; mkdir -p "$m"
mk(){ # $1 = skill name, $2 = Covers line
  mkdir -p "$m/.claude/skills/verify-$1"; printf -- '---\nname: verify-%s\n---\n\n# Verify\n\nSurface: web\nCovers: %s\n' "$1" "$2" > "$m/.claude/skills/verify-$1/SKILL.md"; }
mrun(){ (cd "$m" && python3 "$c" --match "$@" 2>&1; echo "rc=$?"); }
check "T1 --match: .claude/skills missing exits 3" "$(mrun server.js)" "rc=3"
mkdir -p "$m/.claude/skills/other"
check "T1 --match: no verify-* folder exits 3" "$(mrun server.js)" "rc=3"
mk web 'server.js, basket.js, package.json'
check "T1 --match: one matching skill" "$(mrun server.js)" "web
rc=0"
mk api 'api/*, server.js'
check "T1 --match: two matching, sorted, prefix dropped" "$(mrun server.js)" "api
web
rc=0"
check "T1 --match: none matching with skills present exits 1" "$(mrun README.txt lib/x.py)" "rc=1"
check "T1 --match: any one file is enough" "$(mrun README.txt api/v1/routes.js)" "api
rc=0"
mk front 'apps/front/*, packages/shared/*'
check "T1 --match: workspace-dependency glob matches" "$(mrun packages/shared/src/util.ts)" "front
rc=0"
check "T1 --match: matching is case-sensitive" "$(mrun Server.js)" "rc=1"
check "T1 --match: no files exits 2" "$(mrun)" "check-verify-skill: no files given
rc=2"
if [ "$(id -u)" != 0 ]; then
  chmod 000 "$m/.claude/skills"
  check "T1 --match: unreadable folder exits 2" "$(mrun server.js)" "check-verify-skill: cannot read .claude/skills
rc=2"
  chmod 755 "$m/.claude/skills"
  chmod 000 "$m/.claude/skills/verify-web/SKILL.md"
  check "T1 --match: an unreadable SKILL.md exits 2" "$(mrun server.js)" "check-verify-skill: cannot read .claude/skills
rc=2"
  chmod 644 "$m/.claude/skills/verify-web/SKILL.md"
fi
mkdir -p "$m/.claude/skills/verify-empty"
check "T1 --match: a verify-* folder with no SKILL.md exits 2" "$(mrun server.js)" "check-verify-skill: cannot read .claude/skills
rc=2"
rmdir "$m/.claude/skills/verify-empty"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
