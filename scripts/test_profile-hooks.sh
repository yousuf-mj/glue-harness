#!/usr/bin/env bash
# Tests for specs 009 and 022 (profile session-start hooks, folder template, notes keys). Run: bash scripts/test_profile-hooks.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
missing="Glue folder not found at ~/glue/. Create it from the glue-files template in the glue-core plugin."
norules="Glue: ~/glue/standing-rules.md not found. Standing rules not loaded."

for p in personal work; do
  dir="$root/profiles/$p"
  cmd="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["hooks"]["SessionStart"][0]["hooks"][0]["command"])' "$dir/hooks/hooks.json")"
  run(){ HOME="$1" CLAUDE_PLUGIN_ROOT="$dir" bash -c "$cmd"; }
  profile="$(cat "$dir/skills/profile-$p/SKILL.md")"

  # AC-22.3: the personal hook prints only the profile, whatever is in ~/glue.
  # The work hook is unchanged (AC-09.2 to AC-09.4).
  if [ "$p" = personal ]; then
    want_missing="$profile"; want_norules="$profile"; want_rules="$profile"
  else
    want_missing="$profile
$missing"
    want_norules="$profile
$norules"
    want_rules="$profile
# Standing rules

- UK spelling"
  fi

  # T1 -> AC-09.2, AC-09.4, AC-22.3: folder missing
  h="$(mktemp -d)"
  out="$(run "$h")"
  check "T1 $p output with the folder missing" "$out" "$want_missing"
  check "T1 $p hook writes nothing" "$(ls -A "$h")" ""

  # T2 -> AC-09.3, AC-09.4, AC-22.3: folder without standing rules
  mkdir "$h/glue"
  out="$(run "$h")"
  check "T2 $p output with no standing rules" "$out" "$want_norules"
  check "T2 $p hook writes nothing" "$(ls -A "$h/glue")" ""

  # Folder present with rules (AC-22.3 for personal)
  printf '# Standing rules\n\n- UK spelling\n' > "$h/glue/standing-rules.md"
  out="$(run "$h")"
  check "$p output with the folder and rules present" "$out" "$want_rules"
  rm -rf "$h"
done

# T3 -> AC-09.1: template contents
t="$root/core/templates/glue-files"
got="$(cd "$t" && find . -mindepth 1 -maxdepth 1 | sed 's|^\./||' | sort | tr '\n' ' ')"
check "T3 template top level" "$got" "README.md archive areas backups inbox.md learnings.md owl projects resources standing-rules.md "
check "T3 no (work) titles" "$(cd "$root" && git grep -n "(work)" core/templates/ | wc -l | tr -d ' ')" "0"
check "T3 README title" "$(head -1 "$t/README.md")" "# Glue"
check "T3 standing rules title and spelling" "$(head -1 "$t/standing-rules.md"):$(grep -c '^- UK spelling$' "$t/standing-rules.md")" "# Standing rules:1"

# T4 -> AC-14.1: work profile parks missed updates in its own Notion database (board set 2026-12-15)
w="$root/profiles/work/skills/profile-work/SKILL.md"
glue="$(sed -n '/^## Glue$/,/^## /p' "$w" | grep -E '^(board|folder|repos|missed-updates|missed-updates\.url):' | tr '\n' '|')"
check "T4 work ## Glue keys" "$glue" "board: 3d712498-0bf9-4bc9-b5fe-ada5baaa1a99|folder: ~/glue/|repos: yousuf-mj/glue-harness|missed-updates: collection://4294a75a-2adc-8142-9701-000bfe9fc089|missed-updates.url: https://app.notion.com/p/4294a75a2adc8117a209d24eb5afa4ef|"

# T5 -> AC-22.2, AC-34.1: personal notes live in Notion; the work profile has no notes key
pp="$root/profiles/personal/skills/profile-personal/SKILL.md"
glue="$(sed -n '/^## Glue$/,/^## /p' "$pp" | grep -E '^[a-z.-]+:' | tr '\n' '|')"
check "T5 personal ## Glue keys" "$glue" "board: 74ef3f29-ee4e-4a18-9987-c80792cc1b88|board.url: https://claude.ai/artifact/FSVjt7tWMt8kusiq46Kv7y|folder: ~/glue/|repos: yousuf-mj/playground-app, yousuf-mj/glue-harness|missed-updates: collection://41c69e9e-1be4-81b6-bb7a-000b29671d6d|missed-updates.url: https://app.notion.com/p/41c69e9e1be48178a0ecdcb040bbda1b|notes: notion|notes.rules: https://app.notion.com/p/43169e9e1be48159b141c2242d04ffea|notes.inbox: collection://43169e9e-1be4-8150-ab9c-000be8005b30|notes.journal: collection://43169e9e-1be4-81ea-859f-000bbad19f44|notes.learnings: collection://43169e9e-1be4-8166-8e06-000b9e6619e3|notes.people: collection://43169e9e-1be4-8135-ae19-000b8243ca8a|notes.process: collection://44969e9e-1be4-810e-a275-000b84950e1d|notes.profile: https://app.notion.com/p/44269e9e1be4815cb5a7ef9db2cfd168|"
check "T5 personal folder comment" "$(grep -c '^# folder: telemetry and backups only$' "$pp")" "1"
check "T5 work has no notes key" "$(sed -n '/^## Glue$/,/^## /p' "$w" | grep -cE '^notes')" "0"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
