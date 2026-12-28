#!/usr/bin/env python3
"""Generate <wiki>/index.md from the frontmatter of every page under wiki/.

Usage: build-index.py <wiki-dir>
"""
import json
import os
import re
import sys
from urllib.parse import quote

SECTIONS = ["", "projects", "hardware", "decisions", "lessons"]
TITLES = {"": "Rules and preferences"}


def frontmatter(path: str) -> dict[str, str]:
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = f.read().split("\n")
    fields: dict[str, str] = {}
    if lines[0].strip() != "---":
        return fields
    for line in lines[1:]:
        if line.strip() == "---":
            break
        m = re.match(r"^([A-Za-z_][\w-]*):\s*(.*?)\s*$", line)
        if m:
            fields[m.group(1)] = unquote_yaml(m.group(2))
    return fields


def unquote_yaml(value: str) -> str:
    if len(value) > 1 and value[0] == value[-1] == '"':
        try:
            return json.loads(value)
        except ValueError:
            return value[1:-1]
    if len(value) > 1 and value[0] == value[-1] == "'":
        return value[1:-1].replace("''", "'")
    return value


def main() -> None:
    root = os.path.abspath(sys.argv[1])
    base = os.path.join(root, "wiki")
    groups: dict[str, list[tuple[str, str]]] = {}
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames[:] = [d for d in dirnames if not d.startswith(".")]
        for name in filenames:
            if not name.endswith(".md"):
                continue
            full = os.path.join(dirpath, name)
            rel = os.path.relpath(full, base)
            section = rel.split(os.sep)[0] if os.sep in rel else ""
            fields = frontmatter(full)
            status = f" ({fields['status']})" if fields.get("status") else ""
            summary = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", fields.get("summary") or "(no summary)")
            link = quote(f"wiki/{rel}")
            groups.setdefault(section, []).append((rel[:-3], f"- [{name[:-3]}]({link}) — {summary}{status}"))

    out = ["# Index", "", "Generated from page frontmatter by the ps-wiki plugin on every sync. Do not edit."]
    for section in SECTIONS + sorted(set(groups) - set(SECTIONS)):
        if section in groups:
            title = TITLES.get(section, section.capitalize())
            out += ["", f"## {title}", "", *(line for _, line in sorted(groups[section]))]
    text = "\n".join(out) + "\n"

    path = os.path.join(root, "index.md")
    if os.path.exists(path):
        with open(path, encoding="utf-8", errors="replace") as f:
            if f.read() == text:
                return
    tmp = f"{path}.tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(text)
    os.replace(tmp, path)


if __name__ == "__main__":
    main()
