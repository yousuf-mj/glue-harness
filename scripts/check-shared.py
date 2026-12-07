#!/usr/bin/env python3
"""Check that shared blocks in core skills match across files (spec 016).

A shared block sits between `<!-- shared:<name> -->` and `<!-- /shared:<name> -->`.
Every file under core/skills/ that contains the block must hold byte-identical
text between the markers.

Usage, from the repo root:
  python3 scripts/check-shared.py
Prints "file: shared:<name> differs from <first file>" for each mismatch and
exits 1, or prints "check-shared: ok" and exits 0. Files are read in sorted path
order; the first file holding a closed block is the one the others are compared
with. An opening marker with no closing marker prints
"file: shared:<name> has no closing marker" and exits 1.
"""
import os
import re
import sys

ROOT = os.path.join("core", "skills")
OPEN_RE = re.compile(r"<!-- shared:([a-z0-9-]+) -->")


def blocks(text):
    """Return {name: text between the markers, or None if the block isn't closed}."""
    found = {}
    for m in OPEN_RE.finditer(text):
        name = m.group(1)
        end = text.find(f"<!-- /shared:{name} -->", m.end())
        found[name] = None if end == -1 else text[m.end():end]
    return found


def main():
    paths = []
    for folder, _, files in os.walk(ROOT):
        paths += [os.path.join(folder, f) for f in files if f.endswith(".md")]
    first = {}
    fail = False
    for path in sorted(paths):
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        for name, body in blocks(text).items():
            if body is None:
                print(f"{path}: shared:{name} has no closing marker")
                fail = True
            elif name not in first:
                first[name] = (path, body)
            elif body != first[name][1]:
                print(f"{path}: shared:{name} differs from {first[name][0]}")
                fail = True
    if fail:
        return 1
    print("check-shared: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
