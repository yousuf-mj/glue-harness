#!/usr/bin/env bash
# Tests for spec 012 (core rename). Run: bash scripts/test_core-rename.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
moved="Moved ~/glue/.harness/ to ~/glue/.glue/"

# T2 -> AC-12.5: me, journal and people carry the same script-folder line; it moves .harness/ once
lines="$(cd "$root" && grep -h '^ *D="\$G/\.glue";' core/skills/me/SKILL.md core/skills/journal/SKILL.md core/skills/people/SKILL.md | sed 's/^ *//')"
check "T2 me, journal and people each have the line" "$(printf '%s\n' "$lines" | grep -c .)" "3"
check "T2 the three lines are identical" "$(printf '%s\n' "$lines" | sort -u | grep -c .)" "1"
snippet="$(printf '%s\n' "$lines" | head -1)"
run(){ G="$1" bash -c "$snippet"'; echo "D=$D"'; }

g="$(mktemp -d)"
mkdir -p "$g/.harness/telemetry"; printf '# harness-scripts-version: 0.1.8\n' > "$g/.harness/telemetry/mark.py"
out="$(run "$g")"
check "T2 first run moves and says wording #25" "$out" "$moved
D=$g/.glue"
check "T2 .glue/ holds the scripts, .harness/ is gone" "$( [ -f "$g/.glue/telemetry/mark.py" ] && [ ! -e "$g/.harness" ] && echo yes)" "yes"
out="$(run "$g")"
check "T2 second run is silent" "$out" "D=$g/.glue"

g2="$(mktemp -d)"; mkdir -p "$g2/.harness" "$g2/.glue"
out="$(run "$g2")"
check "T2 both exist: no move, use .glue/" "$out:$( [ -d "$g2/.harness" ] && echo kept)" "D=$g2/.glue:kept"

g3="$(mktemp -d)"; mkdir -p "$g3/.harness"; chmod 555 "$g3"
out="$(run "$g3")"
chmod 755 "$g3"
check "T2 move fails: one line, keep .harness/ this run" "$out" "Couldn't move ~/glue/.harness/ to ~/glue/.glue/: using .harness/ for now
D=$g3/.harness"

g4="$(mktemp -d)"
out="$(run "$g4")"
check "T2 neither exists: silent, .glue/" "$out" "D=$g4/.glue"
rm -rf "$g" "$g2" "$g3" "$g4"

check "T2 mark.py version line" "$(sed -n 2p "$root/core/hooks/mark.py")" "# glue-scripts-version: 0.2.0"
check "T2 telemetry_report.py version line" "$(sed -n 2p "$root/core/hooks/telemetry_report.py")" "# glue-scripts-version: 0.2.0"
check "T2 people scripts keep people-scripts-version" "$(cd "$root" && grep -l 'people-scripts-version' core/skills/people/create.sh core/skills/people/feed.sh | wc -l | tr -d ' ')" "2"
check "T2 no script path under .harness/ in the folder users" "$(cd "$root" && grep -nE '\.harness/(telemetry|people)|harness-scripts-version' core/skills/me/SKILL.md core/skills/journal/SKILL.md core/skills/people/SKILL.md core/hooks/mark.py core/hooks/telemetry_report.py | grep -c .)" "0"
check "T2 folder users read folder: from ## Glue" "$(cd "$root" && grep -l 'folder:' core/skills/me/SKILL.md core/skills/journal/SKILL.md core/skills/people/SKILL.md | wc -l | tr -d ' ')" "3"

# T3 -> AC-12.6, AC-35.1 (marketplace list): plugin names, versions and the marketplace name
name_ver(){ python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["name"]+" "+d["version"])' "$1"; }
core_nv="$(name_ver "$root/core/.claude-plugin/plugin.json")"
# 0.2.0 or later: later specs bump glue-core past the rename release
check "T3 core plugin (glue-core, 0.2.0 or later)" "$(echo "$core_nv" | awk '{split($2,v,"."); print ($1=="glue-core" && (v[1]>0 || v[2]>=2)) ? "ok" : $0}')" "ok"
# 0.2.0 or later: spec 022 bumps glue-personal past the rename release (owner, 9 Dec 2026)
personal_nv="$(name_ver "$root/profiles/personal/.claude-plugin/plugin.json")"
check "T3 personal plugin (glue-personal, 0.2.0 or later)" "$(echo "$personal_nv" | awk '{split($2,v,"."); print ($1=="glue-personal" && (v[1]>0 || v[2]>=2)) ? "ok" : $0}')" "ok"
check "T3 work plugin" "$(name_ver "$root/profiles/work/.claude-plugin/plugin.json")" "glue-work 0.2.0"
market="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["name"]+": "+", ".join(p["name"]+"="+p["source"] for p in d["plugins"]))' "$root/.claude-plugin/marketplace.json")"
check "T3 marketplace" "$market" "glue: glue-core=./core, glue-work=./profiles/work, glue-personal=./profiles/personal, token-meter=./mods/token-meter, glue-starter=./profiles/starter"
check "T3 update command renamed" "$( [ -f "$root/core/commands/update-glue.md" ] && [ ! -e "$root/core/commands/update-harness.md" ] && echo yes)" "yes"
check "T3 pull-core.sh and update-glue.md use only glue names" "$(cd "$root" && grep -n 'harness' core/hooks/pull-core.sh core/commands/update-glue.md | grep -c .)" "0"
check "T3 pull-core.sh updates all four plugins" "$(grep -cE 'claude plugin update glue-(core|work|personal|starter)@glue' "$root/core/hooks/pull-core.sh")" "4"
check "T3 update-glue.md updates all four plugins" "$(grep -cE 'claude plugin update glue-(core|work|personal|starter)@glue' "$root/core/commands/update-glue.md")" "4"

# T1 -> AC-12.1, AC-12.2, AC-12.7: the real tree passes; add-to-glue replaces add-to-quest
check "T1 check-names passes on the repo" "$(cd "$root" && bash scripts/check-names.sh)" "check-names: ok"
check "T1 GLOSSARY and README use only the new names" "$(cd "$root" && bash scripts/check-names.sh --words GLOSSARY.md README.md)" "check-names: ok"
a="$root/core/skills/add-to-glue/SKILL.md"
check "T1 add-to-glue name" "$(sed -n 2p "$a")" 'name: "add-to-glue"'
check "T1 add-to-glue triggers" "$(sed -n 3p "$a" | grep -c "Use on 'add to glue', 'update Glue'")" "1"
check "T1 add-to-quest folder is gone" "$( [ ! -e "$root/core/skills/add-to-quest" ] && echo gone)" "gone"
check "T1 add-to-quest appears only in the allow-listed catch-up line" "$(cd "$root" && grep -rln 'add-to-quest' core profiles)" "core/skills/add-to-glue/SKILL.md"
check "T1 that line is in the allow list" "$(cd "$root" && grep -c '^core/skills/add-to-glue/SKILL.md:.*(from add-to-quest)' scripts/check-names.allow)" "1"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
