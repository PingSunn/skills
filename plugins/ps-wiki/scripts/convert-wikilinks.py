#!/usr/bin/env python3
"""Convert Obsidian [[wikilinks]] to relative Markdown links.

Usage: convert-wikilinks.py <wiki-dir> [--dry-run] [--exclude DIR]... [--rename OLD=NEW]...
"""
import argparse
import os
import re
import sys
from urllib.parse import quote

WIKILINK = re.compile(r"(!?)\[\[([^\[\]\n]+?)\]\]")
FENCE = re.compile(r"^\s*(```|~~~)")
INLINE_CODE = re.compile(r"(`+)(.+?)\1")


def slugify(heading: str) -> str:
    s = heading.strip().lower()
    s = re.sub(r"[^\w\- ]", "", s, flags=re.UNICODE)
    return s.replace(" ", "-")


def build_index(root: str, excludes: set[str]) -> dict[str, list[str]]:
    index: dict[str, list[str]] = {}
    for dirpath, dirnames, filenames in os.walk(root):
        rel = os.path.relpath(dirpath, root)
        dirnames[:] = [d for d in dirnames if not d.startswith(".") and os.path.normpath(os.path.join(rel, d)) not in excludes]
        for name in filenames:
            full = os.path.join(dirpath, name)
            relpath = os.path.relpath(full, root)
            stem = name[:-3] if name.endswith(".md") else name
            index.setdefault(stem.lower(), []).append(relpath)
            if name.endswith(".md"):
                index.setdefault(relpath[:-3].lower(), []).append(relpath)
    return index


def link_target(path: str) -> str:
    return quote(path, safe="/-_.~")


def convert_line(line: str, src_rel: str, index, renames, stats) -> str:
    spans = []
    for m in INLINE_CODE.finditer(line):
        spans.append((m.start(), m.end()))

    def in_code(pos: int) -> bool:
        return any(a <= pos < b for a, b in spans)

    def repl(m: re.Match) -> str:
        if in_code(m.start()):
            return m.group(0)
        embed, inner = m.group(1), m.group(2)
        target, _, alias = inner.partition("|")
        target, _, heading = target.partition("#")
        target = target.strip()
        target = renames.get(target, target)
        text = (alias or target).strip()
        anchor = f"#{slugify(heading)}" if heading else ""
        if not target:
            stats["converted"] += 1
            return f"[{alias.strip() or heading.strip()}]({anchor})"
        hits = index.get(target.lower()) or index.get(target.lower().removesuffix(".md"))
        if not hits:
            stats["unresolved"].append((src_rel, target))
            return f"`{text}`"
        dest = sorted(hits, key=len)[0]
        rel = os.path.relpath(dest, os.path.dirname(src_rel) or ".")
        stats["converted"] += 1
        return f"{embed}[{text}]({link_target(rel)}{anchor})"

    return WIKILINK.sub(repl, line)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("root")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--exclude", action="append", default=[])
    ap.add_argument("--rename", action="append", default=[])
    args = ap.parse_args()

    root = os.path.abspath(args.root)
    excludes = {os.path.normpath(e) for e in args.exclude}
    renames = dict(r.split("=", 1) for r in args.rename)
    index = build_index(root, excludes)
    stats = {"converted": 0, "unresolved": [], "files": 0}

    md_files = sorted({p for paths in index.values() for p in paths if p.endswith(".md")})
    for src_rel in md_files:
        full = os.path.join(root, src_rel)
        with open(full, encoding="utf-8") as f:
            lines = f.read().split("\n")
        out, fenced = [], False
        for line in lines:
            if FENCE.match(line):
                fenced = not fenced
                out.append(line)
                continue
            out.append(line if fenced else convert_line(line, src_rel, index, renames, stats))
        new = "\n".join(out)
        if new != "\n".join(lines):
            stats["files"] += 1
            if not args.dry_run:
                with open(full, "w", encoding="utf-8") as f:
                    f.write(new)

    print(f"files changed: {stats['files']}, links converted: {stats['converted']}, unresolved (left as `code`): {len(stats['unresolved'])}")
    for src, target in stats["unresolved"]:
        print(f"  unresolved: {src}: {target}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
