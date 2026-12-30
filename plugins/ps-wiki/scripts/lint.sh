#!/usr/bin/env bash
# Usage: lint.sh [--strict] [wiki-dir]   (exit 2 when the wiki dir does not exist)
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"
strict=0
dir=""
for a in "$@"; do
  case "$a" in
    --strict) strict=1 ;;
    *) dir="$a" ;;
  esac
done
dir="${dir:-$PS_WIKI_DIR}"
[ -d "$dir" ] || { echo "lint: no wiki at $dir" >&2; exit 2; }

links="$(bash "$here/check-links.sh" "$dir" 2>&1 | grep -E '^(broken|wikilink):')"

LINT_LINKS="$links" python3 - "$dir" "$strict" <<'PY'
import os, re, sys, datetime
root, strict = os.path.abspath(sys.argv[1]), sys.argv[2] == "1"
today = datetime.date.today()
findings = []

def add(check, path, detail=""):
    findings.append((check, path, detail))

def md_files(sub):
    base = os.path.join(root, sub)
    out = []
    for d, dirs, files in os.walk(base):
        dirs[:] = [x for x in dirs if not x.startswith(".")]
        out += [os.path.join(d, f) for f in sorted(files) if f.endswith(".md")]
    return sorted(out)

def rel(p):
    return os.path.relpath(p, root)

def lines_of(p):
    with open(p, encoding="utf-8", errors="replace") as f:
        return f.read().split("\n")

def frontmatter(p):
    ls = lines_of(p)
    if not ls or ls[0].strip() != "---":
        return None
    fm, key = {}, None
    for l in ls[1:]:
        if l.strip() == "---":
            return fm
        m = re.match(r"^([A-Za-z_][\w-]*):\s*(.*?)\s*$", l)
        if m:
            key = m.group(1)
            fm[key] = m.group(2)
        elif key and not fm[key] and re.match(r"^\s*-\s+\S", l):
            fm[key] = l.strip()
    return None

def parse_date(s):
    try:
        return datetime.datetime.strptime(s.strip().strip("\"'")[:10], "%Y-%m-%d").date()
    except ValueError:
        return None

for l in os.environ.get("LINT_LINKS", "").splitlines():
    m = re.match(r"^(broken|wikilink): ([^:]+):(\d+)(?::\s*(.*))?$", l)
    if m:
        add("broken links", f"{m.group(2)}:{m.group(3)}", m.group(4) or "leftover wikilink")

wiki_pages = md_files("wiki")
types = ["project", "hardware", "concept", "person", "decision", "lesson", "preference"]
common = ["type", "summary", "created", "updated"]
extra = {
    "project": ["status"],
    "decision": ["project", "date"],
    "lesson": ["project", "date", "severity"],
}
for p in wiki_pages:
    fm = frontmatter(p)
    if fm is None:
        add("frontmatter missing keys", rel(p), "no frontmatter")
        continue
    need = common + extra.get(fm.get("type", ""), [])
    if fm.get("type") and fm["type"] not in types:
        add("unknown page types", rel(p), fm["type"])
    miss = [k for k in need if not fm.get(k)]
    if miss:
        add("frontmatter missing keys", rel(p), "missing " + ", ".join(miss))

for p in wiki_pages:
    fm = frontmatter(p) or {}
    if fm.get("type") == "project" and fm.get("status") == "active":
        u = parse_date(fm.get("updated", ""))
        if u and (today - u).days > 90:
            add("stale active projects", rel(p), f"updated {u} ({(today - u).days} days ago)")

def norm(name):
    n = re.sub(r"[^a-z0-9]", "", os.path.splitext(name)[0].lower())
    return n[:-1] if n.endswith("s") and len(n) > 3 else n
groups = {}
for p in wiki_pages:
    groups.setdefault(norm(os.path.basename(p)), []).append(rel(p))
def project_group(paths):
    return all(x.startswith("wiki/projects/") for x in paths)
for g in groups.values():
    if len(g) > 1 and not project_group(g):
        add("near-duplicate page names", g[0], "also: " + ", ".join(g[1:]))

secrets = [
    ("AWS access key", r"AKIA[0-9A-Z]{16}"),
    ("GitHub token", r"\b(gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})"),
    ("API key (sk-)", r"\bsk-[A-Za-z0-9_-]{20,}"),
    ("Slack token", r"\bxox[abprs]-[A-Za-z0-9-]{10,}"),
    ("private key block", r"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
    ("bearer token", r"(?i)\bbearer\s+[A-Za-z0-9._~+/=-]{20,}"),
    ("URL with password", r"://[^/\s:@]+:[^/\s:@]{3,}@"),
]
cred = re.compile(r"(?i)\b(password|passwd|secret|api[_-]?key|access[_-]?token|auth[_-]?token)\b[\"']?\s*[:=]\s*[\"']?([^\s\"']+)")
stop = {"required", "optional", "none", "null", "changeme", "example", "placeholder", "redacted", "see", "stored", "lives", "in", "set", "true", "false"}

def credential_value(v):
    v = v.strip("`,.;)")
    if not v or v.lower() in stop or re.match(r"^(<|\$|x{3,}|\*{3,})", v, re.I):
        return False
    return len(v) >= 12 or (len(v) >= 8 and re.search(r"\d", v) is not None)

for p in wiki_pages + [x for x in [os.path.join(root, "proposed-rules.md")] if os.path.exists(x)]:
    for n, l in enumerate(lines_of(p), 1):
        hit = next((label for label, rx in secrets if re.search(rx, l)), None)
        if hit is None and any(credential_value(m.group(2)) for m in cred.finditer(l)):
            hit = "credential assignment"
        if hit:
            add("secret-looking patterns", f"{rel(p)}:{n}", hit)

for p in wiki_pages:
    n = len(lines_of(p)) - 1
    if (frontmatter(p) or {}).get("type") == "project" and n > 150:
        add("project pages over 150 lines", rel(p), f"{n} lines")

for p in wiki_pages:
    fence = re.compile(r"^\s*(```|~~~)")
    body, fenced, on = [], False, False
    for l in lines_of(p):
        if fence.match(l):
            fenced = not fenced
        elif not fenced and not on and re.match(r"^## Agent rules\s*$", l):
            on = True
            continue
        elif not fenced and on and l.startswith("## "):
            break
        if on:
            body.append(l)
    if not on:
        continue
    while body and not body[-1].strip():
        body.pop()
    while body and not body[0].strip():
        body.pop(0)
    if len(body) > 40:
        add("Agent rules over 40 lines", rel(p), f"{len(body)} lines")

unsourced = []
for p in wiki_pages:
    fm = frontmatter(p) or {}
    if fm.get("type") in ("concept", "decision", "hardware", "person") and fm.get("sources", "") in ("", "[]"):
        unsourced.append(rel(p))

order = []
for c, _, _ in findings:
    if c not in order:
        order.append(c)
for c in order:
    print(f"## {c}")
    for cc, path, detail in findings:
        if cc == c:
            print(f"  {path}" + (f"  {detail}" if detail else ""))
if unsourced:
    print(f"warning: {len(unsourced)} knowledge pages without sources")
    for path in unsourced:
        print(f"  {path}")
print(f"{len(findings)} findings")
sys.exit(1 if strict and findings else 0)
PY
