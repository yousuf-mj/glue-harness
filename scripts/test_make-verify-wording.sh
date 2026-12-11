#!/usr/bin/env bash
# Tests for specs 019, 020 and 021 (references/wording.md, AC-19.15; build-from-spec/references/verify-skill.md, AC-21.13). Run: bash scripts/test_make-verify-wording.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$(python3 - "$root" <<'PY'
import re, sys
root = sys.argv[1]
table = open(root + "/docs/designs/make-verify-wording.md", encoding="utf-8").read()
ref = open(root + "/core/skills/make-verify/references/wording.md", encoding="utf-8").read()
rows = {}
for line in table.splitlines():
    cells = [c.strip() for c in line.strip().strip("|").split("|")]
    if len(cells) == 10 and cells[0].isdigit():
        n = int(cells[0])
        col = {"A": 3, "B": 4, "C": 5}[cells[8]]
        rows[n] = cells[col]
sections = {}
for m in re.finditer(r"^## #(\d+)\n\n(.*?)(?=\n\n## #|\n*\Z)", ref, re.S | re.M):
    sections[int(m.group(1))] = m.group(2).strip()
wanted = [1, 2] + list(range(5, 11)) + list(range(17, 29)) + [30]
for n in wanted:
    if n not in sections:
        print("FAIL - row %d has no section" % n)
    elif sections[n] != rows[n]:
        print("FAIL - row %d text differs: [%s] vs [%s]" % (n, sections[n], rows[n]))
    else:
        print("ok   - row %d matches" % n)
for n in sections:
    if n not in wanted:
        print("FAIL - unexpected section #%d" % n)
# spec 021: texts of build-from-spec, under "## Texts" as "### #N" sections
bref = open(root + "/core/skills/build-from-spec/references/verify-skill.md", encoding="utf-8").read()
texts = bref.split("\n## Texts\n", 1)[1] if "\n## Texts\n" in bref else ""
bsec = {}
for m in re.finditer(r"^### #(\d+)\n\n(.*?)(?=\n\n### #|\n\n## |\n*\Z)", texts, re.S | re.M):
    bsec[int(m.group(1))] = m.group(2).strip()
bwanted = list(range(11, 18)) + [29, 31, 32]
for n in bwanted:
    if n not in bsec:
        print("FAIL - build-from-spec row %d has no section" % n)
    elif bsec[n] != rows[n]:
        print("FAIL - build-from-spec row %d text differs: [%s] vs [%s]" % (n, bsec[n], rows[n]))
    else:
        print("ok   - build-from-spec row %d matches" % n)
for n in bsec:
    if n not in bwanted:
        print("FAIL - build-from-spec: unexpected section #%d" % n)
PY
)"
echo "$out"
fails=$(echo "$out" | grep -c '^FAIL')
[ "$(echo "$out" | grep -c '^ok')" -eq 31 ] || fails=$((fails+1))
[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
