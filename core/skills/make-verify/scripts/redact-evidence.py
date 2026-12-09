#!/usr/bin/env python3
"""Redact secrets from an evidence folder (spec 019, C7).

Usage: redact-evidence.py [--check-only] [--skill-dir DIR] DIR
Rewrites every file under DIR except *.png in place, then re-scans. With
--check-only nothing is rewritten and any match exits 1. A match that
survives prints "<file>:<line>: <pattern-name>" (never the value) and exits 1.
Exit 0 if clean, 2 if DIR is unreadable. Python 3.9+, standard library only.

Patterns: header, json-key, url-param, jwt, bearer, env-value.
env-value: values of 8+ characters of the env vars named in the `## Cloud setup`
bullets of DIR/SKILL.md (--skill-dir), taken from the process environment and
from .env* files in the current folder.
"""
import os
import re
import sys

MARK = "[redacted]"
WORDS = ("token", "secret", "password", "passwd", "apikey", "api_key", "auth",
         "session", "cookie", "jwt")
HEADER = re.compile(r"^(\s*(?:Authorization|Cookie|Set-Cookie|X-Api-Key)\s*:\s*)(.*?)(\r?\n?)$", re.I)
JSON_KV = re.compile(r'("((?:[^"\\]|\\.)*)"\s*:\s*)("(?:[^"\\]|\\.)*"|-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)')
URL_PARAM = re.compile(r"([?&])([^=&\s#\"']*)=([^&\s#\"']*)")
JWT = re.compile(r"eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+")
BEARER = re.compile(r"(Bearer\s+)([A-Za-z0-9._~+/=-]+)", re.I)


def sensitive(name):
    low = name.lower()
    if low in ("author", "authors"):
        return False
    return any(w in low for w in WORDS)


def sub_header(line):
    m = HEADER.match(line)
    if not m or m.group(2).strip() == MARK:
        return line
    return m.group(1) + MARK + m.group(3)


def sub_json(line):
    def f(m):
        if not sensitive(m.group(2)) or m.group(3) == '"%s"' % MARK:
            return m.group(0)
        return m.group(1) + '"%s"' % MARK
    return JSON_KV.sub(f, line)


def sub_url(line):
    def f(m):
        if not sensitive(m.group(2)) or m.group(3) == MARK:
            return m.group(0)
        return "%s%s=%s" % (m.group(1), m.group(2), MARK)
    return URL_PARAM.sub(f, line)


def sub_jwt(line):
    return JWT.sub(MARK, line)


def sub_bearer(line):
    return BEARER.sub(lambda m: m.group(0) if m.group(2) == MARK else m.group(1) + MARK, line)


def env_names(skill_dir):
    names, inside = [], False
    try:
        with open(os.path.join(skill_dir, "SKILL.md"), encoding="utf-8") as f:
            for line in f:
                if line.startswith("## "):
                    inside = line.strip() == "## Cloud setup"
                elif inside:
                    m = re.match(r"^- `([A-Za-z_][A-Za-z0-9_]*)`:", line)
                    if m:
                        names.append(m.group(1))
    except OSError:
        pass
    return names


def dotenv_values():
    vals = {}
    try:
        entries = sorted(os.listdir("."))
    except OSError:
        return vals
    for n in entries:
        if not (n == ".env" or n.startswith(".env.")) or not os.path.isfile(n):
            continue
        try:
            with open(n, encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if not line or line.startswith("#"):
                        continue
                    if line.startswith("export "):
                        line = line[7:].lstrip()
                    k, sep, v = line.partition("=")
                    if not sep:
                        continue
                    v = v.strip()
                    if len(v) >= 2 and v[0] == v[-1] and v[0] in "\"'":
                        v = v[1:-1]
                    vals.setdefault(k.strip(), []).append(v)
        except (OSError, UnicodeDecodeError):
            pass
    return vals


def env_secrets(skill_dir):
    if not skill_dir:
        return []
    dot = dotenv_values()
    out = set()
    for name in env_names(skill_dir):
        for v in [os.environ.get(name)] + dot.get(name, []):
            if v and len(v) >= 8 and v != MARK:
                out.add(v)
    return sorted(out, key=len, reverse=True)


def make_rules(secrets):
    def sub_env(line):
        for s in secrets:
            line = line.replace(s, MARK)
        return line
    return [("header", sub_header), ("json-key", sub_json), ("url-param", sub_url),
            ("jwt", sub_jwt), ("bearer", sub_bearer), ("env-value", sub_env)]


def files_under(d):
    for root, dirs, names in os.walk(d):
        dirs.sort()
        for n in sorted(names):
            full = os.path.join(root, n)
            if not n.lower().endswith(".png") and not os.path.islink(full):
                yield full


def main(argv):
    check_only, skill_dir, args = False, None, []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--check-only":
            check_only = True
        elif a == "--skill-dir" and i + 1 < len(argv):
            i += 1
            skill_dir = argv[i]
        else:
            args.append(a)
        i += 1
    if len(args) != 1 or not os.path.isdir(args[0]) or not os.access(args[0], os.R_OK):
        print("redact-evidence: cannot read %s" % (args[0] if args else ""))
        return 2
    rules = make_rules(env_secrets(skill_dir))
    problems = []
    for path in files_under(args[0]):
        try:
            with open(path, encoding="utf-8", errors="surrogateescape", newline="") as f:
                lines = f.read().splitlines(keepends=True)
        except OSError:
            continue
        new = []
        for n, line in enumerate(lines, 1):
            cur = line
            for name, fn in rules:
                nxt = fn(cur)
                if nxt != cur:
                    if check_only:
                        problems.append("%s:%d: %s" % (path, n, name))
                    cur = nxt
            new.append(cur)
        if check_only:
            continue
        if new != lines:
            with open(path, "w", encoding="utf-8", errors="surrogateescape", newline="") as f:
                f.write("".join(new))
        for n, line in enumerate(new, 1):
            for name, fn in rules:
                if fn(line) != line:
                    problems.append("%s:%d: %s" % (path, n, name))
    if problems:
        print("\n".join(problems))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
