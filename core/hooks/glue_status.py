#!/usr/bin/env python3
# glue-scripts-version: 0.4.0
"""Print a short read of the Glue folder in one call (specs 028, 030).

Usage: glue_status.py <glue-folder> [--today YYYY-MM-DD] [--match "<title>"]
Sections: open inbox lines, today's journal log, the latest Owl focus, and the
newest hand-off (or the newest whose title matches) with its title and next step. Reads files only, writes nothing, calls no
network. Never fails: always exits 0.
"""
import json, os, re, sys
from datetime import date, datetime

LINE_MAX, NEXT_MAX = 160, 300  # At most 38 lines in all by construction (spec: 50).
INBOX_SHOW, JOURNAL_SHOW = 15, 12
FOCUS_RE = re.compile(r"^focus-(\d{4}-\d{2}-\d{2})-(\d+)\.(json|md)$")
HANDOFF_RE = re.compile(r"^\d{4}-\d{2}-\d{2}-\d{4}\.md$")
# A trailing bracketed date: "(14 Dec)", "(14 December 2026)", "[2026-12-14]". Not "(v2)" or "(3 bugs)".
MONTH = (r"(jan(uary)?|feb(ruary)?|mar(ch)?|apr(il)?|may|june?|july?|aug(ust)?"
         r"|sep(t|tember)?|oct(ober)?|nov(ember)?|dec(ember)?)")
TRAILING_DATE_RE = re.compile(
    r"\s*(\(\s*(\d{4}-\d{2}-\d{2}|\d{1,2}\s+" + MONTH + r"(\s+\d{4})?)\s*\)"
    r"|\[\s*(\d{4}-\d{2}-\d{2}|\d{1,2}\s+" + MONTH + r"(\s+\d{4})?)\s*\])\s*$", re.I)


def cut(text, limit=LINE_MAX):
    return text if len(text) <= limit else text[:limit - 1] + "…"


def read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def today_london():
    try:
        from zoneinfo import ZoneInfo
        return datetime.now(ZoneInfo("Europe/London")).date().isoformat()
    except Exception:
        return date.today().isoformat()


def open_inbox_lines(glue):
    """Open lines of inbox.md, oldest first: start "- " and aren't ticked (Owl's sweep rule).
    Raises FileNotFoundError when there is no inbox.md, OSError when it can't be read."""
    path = os.path.join(glue, "inbox.md")
    if not os.path.isfile(path):
        raise FileNotFoundError(path)
    return [l.rstrip() for l in read(path).splitlines()
            if l.startswith("- ") and not l.startswith(("- [x]", "- [X]"))]


def inbox(glue):
    try:
        open_lines = open_inbox_lines(glue)
    except FileNotFoundError:
        return ["## Inbox: no inbox.md"]
    except OSError:
        return ["## Inbox: unreadable inbox.md"]
    n = len(open_lines)
    head = "## Inbox: %d open" % n + (" (newest %d)" % INBOX_SHOW if n > INBOX_SHOW else "")
    out = [head] + [cut(l) for l in reversed(open_lines[-INBOX_SHOW:])]
    if n > INBOX_SHOW:
        out.append("…and %d more" % (n - INBOX_SHOW))
    return out


def journal(glue, day):
    path = os.path.join(glue, "journal", day + ".md")
    if not os.path.isfile(path):
        return ["## Journal %s: no file" % day]
    try:
        lines = read(path).splitlines()
    except OSError:
        return ["## Journal %s: unreadable journal/%s.md" % (day, day)]
    log, on = [], False
    for l in lines:
        if l.startswith("## "):
            on = l.strip().lower() == "## log"
        elif on and l.strip():
            log.append(l.strip())
    out = ["## Journal %s: %d lines (last %d)" % (day, len(log), JOURNAL_SHOW)]
    return out + [cut(l if l.startswith("- ") else "- " + l) for l in log[-JOURNAL_SHOW:]]


def front_matter(text):
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        raise ValueError("no front matter")
    data = {}
    for l in lines[1:]:
        if l.strip() == "---":
            return data
        m = re.match(r"^([A-Za-z]\w*):\s*(.*)$", l)
        if m:
            v = m.group(2).strip()
            if len(v) >= 2 and v[0] == v[-1] and v[0] in "\"'":
                v = v[1:-1]
            data[m.group(1)] = None if v in ("", "null", "~") else v
    raise ValueError("front matter not closed")


def load_focus(path):
    text = read(path)
    data = json.loads(text) if path.endswith(".json") else front_matter(text)
    if not isinstance(data, dict) or not data.get("focus"):
        raise ValueError("no focus")
    return data


def latest_focus(glue):
    """Owl's latest focus record: (record or None, unreadable-file notes, any focus file found)."""
    folder = os.path.join(glue, "owl")
    try:
        names = os.listdir(folder)
    except OSError:
        names = []
    found = {}
    for name in names:
        m = FOCUS_RE.match(name)
        if m and os.path.isfile(os.path.join(folder, name)):
            found.setdefault((m.group(1), int(m.group(2))), []).append(name)
    if not found:
        return None, [], False
    # Owl's rule: highest date, then highest N, then the later startedAt.
    group = sorted(found[max(found)])
    loaded, bad = [], []
    for name in group:
        try:
            loaded.append(load_focus(os.path.join(folder, name)))
        except Exception:
            bad.append("unreadable owl/" + name)
    if not loaded:
        return None, bad, True
    return max(loaded, key=lambda d: str(d.get("startedAt") or "")), bad, True


def owl(glue):
    f, bad, any_found = latest_focus(glue)
    if not any_found:
        return ["## Owl focus: none"]
    if f is None:
        return ["## Owl focus: " + bad[0]] + bad[1:]
    status = str(f.get("status") or "unknown")
    started = re.search(r"T?(\d{2}:\d{2})", str(f.get("startedAt") or ""))
    out = [cut("## Owl focus: %s · %s · budget %s min · started %s" % (
        f.get("focus"), status, f.get("budget") if f.get("budget") is not None else "?",
        started.group(1) if started else "?"))]
    if status != "active":
        out.append(cut("Outcome: %s" % (f.get("outcome") or "none")))
    return out + bad


def title_key(text):
    """Spec 030 match rule: no leading # or spaces, no trailing bracketed date,
    lower case, spaces collapsed."""
    text = TRAILING_DATE_RE.sub("", text.strip().lstrip("\ufeff#").strip())
    return " ".join(text.lower().split())


def first_line(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.readline().strip().lstrip("\ufeff#").strip()
    except OSError:
        return ""


def newest_handoff(glue, match=None):
    """The newest hand-off (or the newest whose title matches) as data, or None when there is none.
    Keys: name, title, note (no-match line or None), next (text, or None), error (or None)."""
    folder = os.path.join(glue, "handoff")
    try:
        names = sorted(n for n in os.listdir(folder)
                       if HANDOFF_RE.match(n) and os.path.isfile(os.path.join(folder, n)))
    except OSError:
        names = []
    if not names:
        return None
    name, note = names[-1], None  # Only YYYY-MM-DD-HHMM.md names count: newest sorts last.
    if match is not None:
        want = title_key(match)
        hits = [n for n in names if title_key(first_line(os.path.join(folder, n))) == want]
        if hits:
            name = hits[-1]
        else:
            note = 'No hand-off titled "%s": showing the newest' % match.strip()
    h = {"name": name, "title": None, "note": note, "next": None, "error": None}
    try:
        lines = read(os.path.join(folder, name)).splitlines()
    except OSError:
        h["error"] = "unreadable file"
        return h
    h["title"] = lines[0].strip().lstrip("\ufeff#").strip() if lines else ""
    words, on = [], False
    # A "# " title on line 1 (spec 030) is never the next-step heading: its theme may say "next step".
    body = lines[1:] if lines and lines[0].lstrip("\ufeff").startswith("# ") else lines
    for l in body:
        if l.startswith("#"):
            if on:
                break
            on = "next step" in l.lower()
        elif on and l.strip():
            words.append(l.strip())
    h["next"] = " ".join(" ".join(words).split()) or None
    return h


def handoff(glue, match=None):
    h = newest_handoff(glue, match)
    if h is None:
        return ["## Hand-off: none"]
    head = cut("## Hand-off: handoff/" + h["name"])
    note = [cut(h["note"])] if h["note"] else []
    if h["error"]:
        return [head] + note + ["Next step: " + h["error"]]
    out = [head, cut("Title: " + (h["title"] or "none"))] + note
    return out + [cut("Next step: " + h["next"], NEXT_MAX) if h["next"] else "Next step: not found in file"]


def main(argv):
    if len(argv) < 2:
        print('Usage: glue_status.py <glue-folder> [--today YYYY-MM-DD] [--match "<title>"]')
        return
    glue = argv[1]
    day = None
    if "--today" in argv[2:]:
        i = argv.index("--today", 2)
        if i + 1 < len(argv) and re.match(r"^\d{4}-\d{2}-\d{2}$", argv[i + 1]):
            day = argv[i + 1]
    match = None
    if "--match" in argv[2:]:
        i = argv.index("--match", 2)
        if i + 1 < len(argv) and argv[i + 1].strip() and not argv[i + 1].startswith("--"):
            match = argv[i + 1]
    day = day or today_london()
    if not os.path.isdir(glue):
        print(cut("Glue folder not found: " + glue))
        return
    out = [cut("Glue status · %s · %s" % (day, glue))]
    for part in (lambda: inbox(glue), lambda: journal(glue, day), lambda: owl(glue), lambda: handoff(glue, match)):
        try:
            out += part()
        except Exception as e:
            out.append(cut("## section failed: %s" % e))
    print("\n".join(out))


if __name__ == "__main__":
    try:
        main(sys.argv)
    except Exception as e:
        print(cut("Glue status failed: %s" % e))
    sys.exit(0)
