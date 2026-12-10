#!/usr/bin/env python3
"""Parse a git remote URL (spec 019, C10).

Usage: parse-origin.py <url>   (the output of: git config --get remote.origin.url)
Prints "<host> <owner> <repo>" for a URL, or "dryrun" for a local path or a
file:// URL, and exits 0. Exits 2 with "parse-origin: cannot read <url>" if
the path has fewer than two parts. Python 3.9+, standard library only.
"""
import re
import sys


def parse(url):
    if url.startswith("file://") or url.startswith(("/", ".", "~")):
        return "dryrun"
    if "://" in url:
        rest = url.split("://", 1)[1]
        host, _, path = rest.partition("/")
        host = host.rsplit("@", 1)[-1]
        host = re.sub(r":\d*$", "", host)
    else:
        m = re.match(r"^(?:[^@/:]+@)?([^/:]+):(.*)$", url)
        if not m:
            return "dryrun"
        host, path = m.group(1), m.group(2)
    path = path.strip("/")
    if path.endswith(".git"):
        path = path[:-4]
    parts = [p for p in path.split("/") if p]
    if not host or len(parts) < 2:
        return None
    return "%s %s %s" % (host, parts[-2], parts[-1])


def main(argv):
    if len(argv) != 1:
        print("usage: parse-origin.py <url>")
        return 2
    out = parse(argv[0])
    if out is None:
        print("parse-origin: cannot read %s" % argv[0])
        return 2
    print(out)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
