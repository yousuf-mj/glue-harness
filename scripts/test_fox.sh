#!/usr/bin/env bash
# Tests for the fox skill, its playbooks and the hand-back. Run: bash scripts/test_fox.sh
set -u
cd "$(dirname "$0")/.." || exit 1
s=core/skills
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
ids(){ grep -oE '^### [A-Z][0-9]+' "$1" | cut -c5- | tr '\n' ' '; }

# Playbooks: entry IDs are fixed and never reused. Every ID up to the highest is either a live entry
# or named on a "Cut on" line, never both, and no ID appears twice.
book(){ local f="$1" l="$2" live cut max n want=""
  live="$(ids "$f")"; cut="$(grep '^Cut on ' "$f" | grep -oE "\b$l[0-9]+\b" | tr '\n' ' ')"
  max="$(printf '%s\n' $live $cut | tr -d "$l" | sort -n | tail -1)"
  for n in $(seq 1 "${max:-0}"); do want="$want$l$n "; done
  check "$l IDs: none reused, none missing" "$(printf '%s\n' $live $cut | sort -V | tr '\n' ' ')" "$want"
  check "$l has entries" "$([ -n "$live" ] && echo yes)" yes; }
book $s/fox/references/playbook-product.md P
book $s/fox/references/playbook-engineering.md E
book $s/fox/references/playbook-design.md D
book $s/owl/references/playbook.md O
check "owl O2 and O10 are cut" "$(grep '^Cut on ' $s/owl/references/playbook.md | grep -oE '\bO(2|10)\b' | tr '\n' ' ')" "O2 O10 "
for id in $(ids $s/owl/references/playbook.md); do
  check "owl names a moment for $id" "$(grep -qE "^\| .* \| .*\b$id\b.* \|$" $s/owl/SKILL.md && echo yes)" yes
done

# Hand-back: each pipeline skill reads its own lens's playbook and hands back with that lens.
hb(){ local lens="$1" k f; shift; for k in "$@"; do f="$s/$k/SKILL.md"
  check "$k reads the $lens playbook" "$(grep -c "fox/references/playbook-$lens.md" "$f")" 1
  check "$k reads no other lens" "$(grep -c 'fox/references/playbook-' "$f")" 1
  check "$k hands back to fox" "$(grep -c "Write the hand-back note (\`fox\` section 1, \`lens: $lens\`)" "$f")" 1
  check "$k runs sign-off with the note once" "$(grep -cE 'and run `sign-off` with it|with the hand-back note from step' "$f")" 1
  check "$k is told not to name the next skill" "$(grep -c "Don't name the next skill yourself" "$f")" 1
  check "$k has no pipeline line" "$(grep -cE '^(Pipeline|Route|Short route):' "$f")" 0
  check "$k is in fox's $lens row" "$(grep "^| $lens |" $s/fox/SKILL.md | grep -cw -- "$k")" 1
done; }
hb product discover shape roadmap
hb design ux-design ui-design quick-design
hb engineering plan write-spec quick-spec build-from-spec orchestrate-build devex-design retro
# design-sync runs inside other skills, so it reads the playbook but doesn't hand back itself.
check "design-sync reads the design playbook" "$(grep -c '^\*\*First, read Fox.s design playbook\*\* (`../fox/references/playbook-design.md`)' $s/design-sync/SKILL.md)" 1
check "design-sync reads no other lens" "$(grep -c 'fox/references/playbook-' $s/design-sync/SKILL.md)" 1
check "no fixed hand-off left in a pipeline skill" "$(cd $s && grep -niE 'hand off to `|then run `|next step is `|goes on to `|move to `<next' \
  {discover,shape,roadmap,ux-design,ui-design,quick-design,plan,write-spec,quick-spec,build-from-spec,orchestrate-build,devex-design,retro,sign-off}/SKILL.md)" ""

# Who does what: the checklist has one home, and Owl no longer names the next skill.
check "add-to-glue has the checklist" "$(grep -c '^| every pipeline stage that hands back | Fox offered next steps' $s/add-to-glue/SKILL.md)" 1
check "owl has no checklist" "$(grep -c '^| Stage | Check |' $s/owl/SKILL.md)" 0
check "owl names no next skill" "$(grep -ci 'next skill' $s/owl/SKILL.md)" 0
check "sign-off keeps the gate rule" "$(grep -c '^- Never pass a fixed gate or a stop-tier item without an explicit yes' $s/sign-off/SKILL.md)" 1
check "sign-off: park here doesn't approve" "$(grep -c "^- The exception is an option marked .doesn't approve <output>., which includes \"Park here\"" $s/sign-off/SKILL.md)" 1
check "sign-off asks approve and next" "$(grep -c 'Approve, and next:' $s/sign-off/SKILL.md)" 1

echo; if [ "$fails" = 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
