#!/usr/bin/env python3
"""List the top open to-dos in Glue's inbox.md, with suggested 30-minute slots (spec 027).

Usage:
  python3 inbox_todos.py <inbox.md> [--today YYYY-MM-DD] [--free "HH:MM-HH:MM,..."] [--limit 3]

Prints one tab-separated line per to-do: priority (P1, P2, P3 or -), date, slot,
then the text after the priority. Order: P1, P2, P3, then no priority; within each,
the oldest date first, then file order. A to-do is a line `- YYYY-MM-DD · [P<n> · ]<text>`
dated today or earlier that is not an idea, an add-to-glue event or a hand-off.
With --free, each to-do in turn gets the earliest unused 30-minute piece of a free
gap, or `no slot`; without --free the slot is `-`. The rules for reading the inbox
by hand (Claude app) are in ../references/inbox-todos.md; keep the two in step.
"""
import argparse
import datetime
import re
import sys

LINE_RE = re.compile(r"^- (\d{4}-\d{2}-\d{2}) · (?:(P[1-3]) · )?(.*\S)\s*$")
NOT_TODO = ("Idea:", "Stage finished:", "PR opened:", "PR merged:", "Deploy succeeded:", "Note:")
SLOT = 30


def todos(lines, today):
    found = []
    for n, line in enumerate(lines):
        m = LINE_RE.match(line.rstrip("\n"))
        if not m:
            continue
        date, prio, text = m.groups()
        if date > today or text.startswith(NOT_TODO) or "(handoff)" in text:
            continue
        found.append((prio or "-", date, n, text))
    rank = {"P1": 1, "P2": 2, "P3": 3, "-": 4}
    found.sort(key=lambda t: (rank[t[0]], t[1], t[2]))
    return found


def minutes(hhmm):
    h, m = hhmm.split(":")
    return int(h) * 60 + int(m)


def hhmm(mins):
    return f"{mins // 60:02d}:{mins % 60:02d}"


def slots(free):
    """Every 30-minute piece of the free gaps, earliest first, with no overlap.

    Gaps are sorted and overlapping ones merged first. Accepts `-` or `–` between times.
    """
    gaps = []
    for gap in filter(None, (g.strip() for g in free.split(","))):
        start, end = (minutes(x.strip()) for x in gap.replace("–", "-").split("-"))
        gaps.append([start, end])
    merged = []
    for start, end in sorted(gaps):
        if merged and start <= merged[-1][1]:
            merged[-1][1] = max(merged[-1][1], end)
        else:
            merged.append([start, end])
    pieces = []
    for start, end in merged:
        while start + SLOT <= end:
            pieces.append(start)
            start += SLOT
    return [f"{hhmm(s)}-{hhmm(s + SLOT)}" for s in pieces]


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("inbox")
    ap.add_argument("--today", default=datetime.date.today().isoformat())
    ap.add_argument("--free")
    ap.add_argument("--limit", type=int, default=3)
    a = ap.parse_args(argv)
    try:
        with open(a.inbox, encoding="utf-8") as f:
            lines = f.readlines()
    except FileNotFoundError:
        print(f"No inbox.md at {a.inbox}", file=sys.stderr)
        return 1
    pieces = None if a.free is None else slots(a.free)
    for prio, date, _, text in todos(lines, a.today)[: a.limit]:
        if pieces is None:
            slot = "-"
        elif pieces:
            slot = pieces.pop(0)
        else:
            slot = "no slot"
        print(f"{prio}\t{date}\t{slot}\t{text}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
