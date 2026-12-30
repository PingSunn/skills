#!/usr/bin/env bash
# Usage: check-links.sh [wiki-dir]
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
python3 - "${1:-$PS_WIKI_DIR}" <<'PY'
import os, re, sys
from urllib.parse import unquote
root = os.path.abspath(sys.argv[1])
link = re.compile(r"\[[^\]\n]*\]\(<?([^)\s>]+)>?\)")
fence = re.compile(r"^\s*(```|~~~)")
bad = wikilinks = 0
for dirpath, dirnames, files in os.walk(root):
    dirnames[:] = [d for d in dirnames if not d.startswith(".") and d != "deliverables"]
    for name in files:
        if not name.endswith(".md"):
            continue
        full = os.path.join(dirpath, name)
        if os.path.relpath(full, root) == "log.md":
            continue
        fenced = False
        for n, line in enumerate(open(full, encoding="utf-8"), 1):
            if fence.match(line):
                fenced = not fenced
                continue
            if fenced:
                continue
            code_free = re.sub(r"`[^`]*`", "", line)
            if "[[" in code_free:
                wikilinks += 1
                print(f"wikilink: {os.path.relpath(full, root)}:{n}")
            for m in link.finditer(code_free):
                target = m.group(1)
                if re.match(r"^[a-z]+:", target) or target.startswith("#"):
                    continue
                path = unquote(target.split("#", 1)[0])
                if not os.path.exists(os.path.normpath(os.path.join(dirpath, path))):
                    bad += 1
                    print(f"broken: {os.path.relpath(full, root)}:{n}: {target}")
print(f"broken links: {bad}, leftover wikilinks: {wikilinks}")
sys.exit(1 if bad or wikilinks else 0)
PY
