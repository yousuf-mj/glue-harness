#!/usr/bin/env python3
"""Check SKILL.md frontmatter and plugin JSON before they reach claude.ai.

Catches the breakages behind f828d70 (angle brackets in a description) and
317e261 (an unquoted description containing ': ').

Usage, from the repo root:
  python3 scripts/check-frontmatter.py [path ...]   (default: core/ profiles/ mods/ .claude-plugin/)
Prints "file:line: problem" for each hit and exits 1, or prints
"check-frontmatter: ok" and exits 0. A path that doesn't exist prints
"check-frontmatter: no such path: <path>" and exits 2.

Rules for each SKILL.md:
- starts with a '---' line and has a closing '---'
- has 'name' and 'description', each on one line and not empty
- 'name' is lower-case kebab-case, at most 64 characters, and matches its folder
- 'description' is at most 1024 characters and has no '<' or '>'
- an unquoted value has no ': ', no ' #', and doesn't start with a YAML indicator
- a quoted value is closed by the same quote and has no unescaped inner quote
Every *.json under .claude-plugin/ folders must parse.
"""
import json
import os
import re
import sys

DEFAULT_PATHS = ["core", "profiles", "mods", ".claude-plugin"]
INDICATORS = tuple("[]{}&*!|>'\"%@`#,?-")
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")


def scalar(value):
    """Return (text, problem) for a one-line YAML scalar."""
    if not value:
        return "", "empty value"
    q = value[0]
    if q in "\"'":
        if len(value) < 2 or value[-1] != q:
            return value, "quoted value is not closed by " + q
        inner = value[1:-1]
        if q == '"':
            if re.search(r'(?<!\\)"', inner):
                return inner, 'unescaped " inside a double-quoted value'
            return inner.replace('\\"', '"'), None
        if re.search(r"(?<!')'(?!')", inner.replace("''", "")):
            return inner, "unescaped ' inside a single-quoted value"
        return inner.replace("''", "'"), None
    if ": " in value or value.endswith(":"):
        return value, "unquoted value contains ': ' (wrap it in double quotes)"
    if " #" in value:
        return value, "unquoted value contains ' #' (wrap it in double quotes)"
    if value.startswith(INDICATORS):
        return value, "unquoted value starts with '%s' (wrap it in double quotes)" % value[0]
    return value, None


def check_skill(path):
    hits = []
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    if not lines or lines[0].rstrip() != "---":
        return [(1, "file must start with a '---' frontmatter line")]
    end = next((i for i in range(1, len(lines)) if lines[i].rstrip() == "---"), None)
    if end is None:
        return [(1, "frontmatter has no closing '---'")]
    fields = {}
    for i in range(1, end):
        line = lines[i]
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        m = re.match(r"^([A-Za-z0-9_-]+):(?: (.*))?$", line)
        if not m:
            hits.append((i + 1, "not a 'key: value' line (multi-line values are not allowed)"))
            continue
        key, raw = m.group(1), (m.group(2) or "").strip()
        text, problem = scalar(raw)
        if problem:
            hits.append((i + 1, "%s: %s" % (key, problem)))
        fields[key] = (i + 1, text)
    folder = os.path.basename(os.path.dirname(path))
    if "name" not in fields:
        hits.append((1, "missing 'name'"))
    else:
        ln, name = fields["name"]
        if name and not NAME_RE.match(name):
            hits.append((ln, "name must be lower-case kebab-case: %s" % name))
        if len(name) > 64:
            hits.append((ln, "name is longer than 64 characters"))
        if name and name != folder:
            hits.append((ln, "name '%s' does not match folder '%s'" % (name, folder)))
    if "description" not in fields:
        hits.append((1, "missing 'description'"))
    else:
        ln, desc = fields["description"]
        if len(desc) > 1024:
            hits.append((ln, "description is %d characters (max 1024)" % len(desc)))
        if "<" in desc or ">" in desc:
            hits.append((ln, "description contains '<' or '>' (claude.ai rejects them; use [name])"))
    return hits


def check_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            json.load(f)
    except ValueError as e:
        return [(getattr(e, "lineno", 1), "invalid JSON: %s" % e)]
    return []


def files_under(path):
    if os.path.isfile(path):
        yield path
        return
    for root, dirs, names in os.walk(path):
        dirs[:] = sorted(d for d in dirs if d not in (".git", "node_modules", "worktrees"))
        for n in sorted(names):
            yield os.path.join(root, n)


def main(argv):
    paths = argv or [p for p in DEFAULT_PATHS if os.path.exists(p)]
    for p in paths:
        if not os.path.exists(p):
            print("check-frontmatter: no such path: %s" % p)
            return 2
    out = []
    for p in paths:
        for f in files_under(p):
            if os.path.basename(f) == "SKILL.md":
                hits = check_skill(f)
            elif f.endswith(".json") and ".claude-plugin" in f.split(os.sep):
                hits = check_json(f)
            else:
                continue
            out += ["%s:%d: %s" % (os.path.normpath(f), ln, msg) for ln, msg in hits]
    if out:
        print("\n".join(out))
        return 1
    print("check-frontmatter: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
