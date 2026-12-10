#!/usr/bin/env python3
"""Check the structure of a generated verify skill (spec 019, C6; spec 020, C5).

Usage: check-verify-skill.py [--skip-glob-check] <skill dir>
       check-verify-skill.py --match <file>...   (spec 021, C1)
Prints each problem as "file:line: problem", then "check-verify-skill: ok" if
there are none. Exit 0 clean, 1 problems, 2 folder unreadable. Python 3.9+,
standard library only, no network.

--match, run from the repo root, prints (sorted, one per line, without the
"verify-" prefix) each .claude/skills/verify-*/ skill whose Covers globs match
any given repo-relative file. Exit 0 if one was printed, 1 if verify skills
exist and none matched, 3 if there are none, 2 if the folder can't be read or
no files were given.

--skip-glob-check skips the check that each Covers glob matches a tracked file
(for fixtures that live inside another repo).
"""
import fnmatch
import os
import re
import subprocess
import sys

NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
INDICATORS = tuple("[]{}&*!|>'\"%@`#,?-")
SECTIONS = ["## Launch", "## Cloud setup", "## Doctor", "## Drive", "## Evidence", "## Cleanup", "## Helpers"]
FEATURE_SECTIONS = ["## Sub-features", "## How to get to it (user POV)", "## Driving it", "## Gotchas"]
HEADER_KEYS = ["Surface", "Covers", "Parallel runs", "Proven in"]
HEADER_FORMAT = {
    "Surface": re.compile(r"^Surface: (web|service|web\+service)$"),
    "Covers": re.compile(r"^Covers: \S+(, \S+)*$"),
    "Parallel runs": re.compile(r"^Parallel runs: (yes|no \(.+\))$"),
    "Proven in": re.compile(r"^Proven in: \S.*$"),
}
INDEX_RE = re.compile(r"^- \[([^\]]*)\]\(([^)]*)\): ?\S")
ANGLE_RE = re.compile(r"<[a-z][a-z-]*>")
WORD_RE = re.compile(r"\b(TODO|TBD)\b")


# --- frontmatter rules, copied from scripts/check-frontmatter.py (it cannot be imported) ---
def scalar(value):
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


def frontmatter(lines, folder):
    """Return (problems, end_index). Problems are (line, text)."""
    if not lines or lines[0].rstrip() != "---":
        return [(1, "file must start with a '---' frontmatter line")], 0
    end = next((i for i in range(1, len(lines)) if lines[i].rstrip() == "---"), None)
    if end is None:
        return [(1, "frontmatter has no closing '---'")], 0
    hits, fields = [], {}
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
    if "name" not in fields:
        hits.append((1, "missing 'name'"))
    else:
        ln, name = fields["name"]
        if name and not NAME_RE.match(name):
            hits.append((ln, "name must be lower-case kebab-case: %s" % name))
        if len(name) > 64:
            hits.append((ln, "name is longer than 64 characters"))
        if name and name != folder:
            hits.append((ln, "name does not match folder"))
    if "description" not in fields:
        hits.append((1, "missing 'description'"))
    else:
        ln, desc = fields["description"]
        if len(desc) > 1024:
            hits.append((ln, "description is %d characters (max 1024)" % len(desc)))
        if "<" in desc or ">" in desc:
            hits.append((ln, "description contains '<' or '>' (claude.ai rejects them; use [name])"))
    return hits, end


def read_lines(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read().split("\n")


def h2s(lines):
    """(line number, heading) for each H2 outside fenced code."""
    out, fenced = [], False
    for i, line in enumerate(lines, 1):
        if line.lstrip().startswith("```"):
            fenced = not fenced
        elif not fenced and line.startswith("## "):
            out.append((i, line.rstrip()))
    return out


def ordered_missing(found, expected):
    """Expected headings that are not found at or after the previous match."""
    missing, pos = [], 0
    for want in expected:
        idx = next((j for j in range(pos, len(found)) if found[j] == want), None)
        if idx is None:
            missing.append(want)
        else:
            pos = idx + 1
    return missing


def header_problems(lines, start):
    """Check the four header lines below the H1 (before the first H2)."""
    h1 = next((i for i in range(start, len(lines)) if lines[i].startswith("# ")), None)
    if h1 is None:
        return [(1, "missing or malformed line: %s" % k) for k in HEADER_KEYS]
    end = next((i for i in range(h1 + 1, len(lines)) if lines[i].startswith("## ")), len(lines))
    block = [(i, lines[i].rstrip()) for i in range(h1 + 1, end) if lines[i].strip()]
    hits, last = [], -1
    for key in HEADER_KEYS:
        j = next((n for n, (_, text) in enumerate(block) if text.startswith(key + ":")), None)
        if j is None or not HEADER_FORMAT[key].match(block[j][1]) or j <= last:
            hits.append(((block[j][0] + 1) if j is not None else (h1 + 1), "missing or malformed line: %s" % key))
        if j is not None:
            last = max(last, j)
    return hits


def covers_globs(lines):
    for i, line in enumerate(lines, 1):
        if line.startswith("Covers:"):
            return i, [g.strip() for g in line[len("Covers:"):].split(",") if g.strip()]
    return 0, []


def tracked_files(skill_dir):
    try:
        top = subprocess.run(["git", "-C", skill_dir, "rev-parse", "--show-toplevel"],
                             capture_output=True, text=True, timeout=30)
        if top.returncode != 0:
            return None
        ls = subprocess.run(["git", "-C", top.stdout.strip(), "ls-files"],
                            capture_output=True, text=True, timeout=30)
        return ls.stdout.splitlines() if ls.returncode == 0 else None
    except (OSError, subprocess.SubprocessError):
        return None


def surface_of(lines):
    for line in lines:
        m = re.match(r"^Surface: (web|service|web\+service)$", line.rstrip())
        if m:
            return m.group(1)
    return None


def h3s_in(lines, h2):
    """H3 headings (outside fences) between the given H2 and the next H2."""
    out, fenced, inside = [], False, False
    for line in lines:
        if line.lstrip().startswith("```"):
            fenced = not fenced
        elif not fenced and line.startswith("## "):
            inside = line.rstrip() == h2
        elif not fenced and inside and line.startswith("### "):
            out.append(line.rstrip())
    return out


def subsection_problems(lines, surface):
    hits = []
    if surface == "web+service":
        for sec in ("Drive", "Evidence"):
            found = h3s_in(lines, "## " + sec)
            for name in ordered_missing(found, ["### Web", "### Service"]):
                hits.append((1, "missing subsection: %s / %s" % (sec, name[4:])))
    elif surface == "service":
        fenced = False
        for i, line in enumerate(lines, 1):
            if line.lstrip().startswith("```"):
                fenced = not fenced
            elif not fenced and line.rstrip() == "### Web":
                hits.append((i, "unexpected subsection: Web"))
    return hits


def script_problems(skill_dir, surface=None):
    hits = []
    sdir = os.path.join(skill_dir, "scripts")
    names = []
    if os.path.isdir(sdir):
        for root, dirs, files in os.walk(sdir):
            dirs[:] = sorted(d for d in dirs if d != "node_modules")
            for n in sorted(files):
                if n in ("package.json", "package-lock.json"):
                    continue
                names.append(os.path.relpath(os.path.join(root, n), skill_dir))
    required = ["scripts/redact-evidence.py"]
    if surface in ("service", "web+service"):
        required.append("scripts/save-exchange.sh")
    for rel in required:
        if rel not in names:
            names.append(rel)
    for rel in sorted(set(names)):
        full = os.path.join(skill_dir, rel)
        if not (os.path.isfile(full) and os.access(full, os.X_OK)):
            hits.append((rel, "script missing or not executable: %s" % rel))
    return hits


def feature_problems(skill_dir):
    hits = []
    fdir = os.path.join(skill_dir, "features")
    index_rel = "features/README.md"
    index = os.path.join(skill_dir, index_rel)
    if not os.path.isfile(index):
        return [(index_rel, "feature file problem: %s" % index_rel)]
    listed = []
    for line in read_lines(index):
        m = INDEX_RE.match(line)
        if m and m.group(2) == m.group(1) + ".md":
            listed.append(m.group(1))
    on_disk = sorted(n for n in os.listdir(fdir) if n.endswith(".md") and n != "README.md")
    for fid in listed:
        if not os.path.isfile(os.path.join(fdir, fid + ".md")):
            hits.append((index_rel, "feature file problem: features/%s.md" % fid))
    for name in on_disk:
        rel = "features/" + name
        fid = name[:-3]
        lines = read_lines(os.path.join(fdir, name))
        sections = [h for _, h in h2s(lines)]
        body = [l for l in lines if l.strip()]
        ok = (NAME_RE.match(fid) is not None and fid in listed and sections == FEATURE_SECTIONS
              and len(body) > 1 and body[0].startswith("# ") and not body[1].startswith("#"))
        if not ok:
            hits.append((rel, "feature file problem: %s" % rel))
    return hits


def strip_code(line):
    return re.sub(r"(`+)(?:(?!\1).)*\1", "", line)


def placeholder_problems(skill_dir):
    hits = []
    for root, dirs, files in os.walk(skill_dir):
        dirs[:] = sorted(d for d in dirs if d != "node_modules")
        for n in sorted(files):
            if not n.endswith(".md"):
                continue
            rel = os.path.relpath(os.path.join(root, n), skill_dir)
            fenced = False
            for i, line in enumerate(read_lines(os.path.join(root, n)), 1):
                if line.lstrip().startswith("```"):
                    fenced = not fenced
                    continue
                for m in WORD_RE.finditer(line):
                    hits.append((rel, i, "placeholder: %s" % m.group(1)))
                if not fenced:
                    for m in ANGLE_RE.finditer(strip_code(line)):
                        hits.append((rel, i, "placeholder: %s" % m.group(0)))
    return hits


def match(files):
    """Spec 021, C1: names of the verify skills whose Covers globs match any file."""
    if not files:
        print("check-verify-skill: no files given")
        return 2
    base = os.path.join(".claude", "skills")
    if not os.path.isdir(base):
        return 3
    try:
        names = sorted(n for n in os.listdir(base)
                       if n.startswith("verify-") and os.path.isdir(os.path.join(base, n)))
    except OSError:
        print("check-verify-skill: cannot read .claude/skills")
        return 2
    if not names:
        return 3
    hits = []
    for name in names:
        try:
            lines = read_lines(os.path.join(base, name, "SKILL.md"))
        except OSError:
            print("check-verify-skill: cannot read .claude/skills")
            return 2
        _, globs = covers_globs(lines)
        if any(fnmatch.fnmatchcase(f, g) for f in files for g in globs):
            hits.append(name[len("verify-"):])
    for h in hits:
        print(h)
    return 0 if hits else 1


def main(argv):
    if argv[:1] == ["--match"]:
        return match(argv[1:])
    skip_glob = "--skip-glob-check" in argv
    args = [a for a in argv if a != "--skip-glob-check"]
    if len(args) != 1:
        print("usage: check-verify-skill.py [--skip-glob-check] <skill dir>")
        return 2
    skill_dir = args[0].rstrip("/") or args[0]
    skill_md = os.path.join(skill_dir, "SKILL.md")
    if not os.path.isdir(skill_dir) or not os.path.isfile(skill_md):
        print("check-verify-skill: cannot read %s" % args[0])
        return 2
    try:
        lines = read_lines(skill_md)
    except (OSError, UnicodeDecodeError):
        print("check-verify-skill: cannot read %s" % args[0])
        return 2

    def out(rel, line, text):
        return "%s:%d: %s" % (os.path.normpath(os.path.join(skill_dir, rel)), line, text)

    problems = []
    fm, end = frontmatter(lines, os.path.basename(os.path.abspath(skill_dir)))
    problems += [out("SKILL.md", ln, t) for ln, t in fm]
    problems += [out("SKILL.md", ln, t) for ln, t in header_problems(lines, end)]
    if not skip_glob:
        ln, globs = covers_globs(lines)
        files = tracked_files(skill_dir) if globs else None
        if files is not None:
            for g in globs:
                if not any(fnmatch.fnmatchcase(f, g) for f in files):
                    problems.append(out("SKILL.md", ln, "glob matches no tracked file: %s" % g))
    found = [h for _, h in h2s(lines)]
    problems += [out("SKILL.md", 1, "missing section: %s" % h) for h in ordered_missing(found, SECTIONS)]
    surface = surface_of(lines)
    problems += [out("SKILL.md", ln, t) for ln, t in subsection_problems(lines, surface)]
    problems += [out(rel, 1, t) for rel, t in script_problems(skill_dir, surface)]
    problems += [out(rel, 1, t) for rel, t in feature_problems(skill_dir)]
    problems += [out(rel, ln, t) for rel, ln, t in placeholder_problems(skill_dir)]
    if problems:
        print("\n".join(problems))
        return 1
    print("check-verify-skill: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
