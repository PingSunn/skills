"""Generate the ps-factory README diagrams (diagram-design default skin).

Regenerate from the repo root:
  python3 docs/ps-factory/diagrams.py docs/ps-factory
  chrome --headless=new --hide-scrollbars --force-device-scale-factor=2 --virtual-time-budget=8000 \
    --window-size=1140,600 --screenshot=docs/ps-factory/agent-team.png file://$PWD/docs/ps-factory/agent-team.html
  chrome ... --window-size=1200,520 --screenshot=docs/ps-factory/story-flow.png file://$PWD/docs/ps-factory/story-flow.html
"""
import pathlib, sys

OUT = pathlib.Path(sys.argv[1])
PAPER, INK, MUTED, SOFT, ACCENT = "#f5f5f5", "#2d3142", "#4f5d75", "#5a6580", "#bf4520"
SANS, MONO = "'Geist',sans-serif", "'Geist Mono',monospace"
STYLE = {
    "focal": dict(fill="rgba(191,69,32,.08)", stroke=ACCENT),
    "backend": dict(fill="#ffffff", stroke=INK),
    "input": dict(fill="rgba(79,93,117,.10)", stroke=SOFT),
    "optional": dict(fill="rgba(45,49,66,.02)", stroke="rgba(45,49,66,.35)", dash="4,3"),
}


def node(cx, cy, w, h, kind, name, sub, tag=None):
    s = STYLE[kind]
    x, y = cx - w / 2, cy - h / 2
    dash = f' stroke-dasharray="{s["dash"]}"' if "dash" in s else ""
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="{PAPER}"/>',
           f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="{s["fill"]}" stroke="{s["stroke"]}"{dash}/>']
    ny = cy + (4 if tag else -2)
    if tag:
        tw = len(tag) * 6 + 12
        color = ACCENT if kind == "focal" else MUTED
        out.append(f'<rect x="{x+8}" y="{y+8}" width="{tw}" height="12" rx="2" fill="none" stroke="{color}" opacity=".5"/>'
                   f'<text x="{x+8+tw/2}" y="{y+17}" fill="{color}" font-family="{MONO}" font-size="8" text-anchor="middle" letter-spacing=".08em">{tag}</text>')
    out.append(f'<text x="{cx}" y="{ny}" fill="{INK}" font-family="{SANS}" font-size="12" font-weight="600" text-anchor="middle">{name}</text>')
    out.append(f'<text x="{cx}" y="{ny+14}" fill="{MUTED}" font-family="{MONO}" font-size="9" text-anchor="middle">{sub}</text>')
    return "\n".join(out)


def label(x, y, text, color=MUTED, anchor="start"):
    w = len(text) * 6 + 8
    rx = x if anchor == "start" else x - w
    return (f'<rect x="{rx}" y="{y-9}" width="{w}" height="12" rx="2" fill="{PAPER}"/>'
            f'<text x="{rx+w/2}" y="{y}" fill="{color}" font-family="{MONO}" font-size="8" text-anchor="middle" letter-spacing=".12em">{text}</text>')


def path(d, accent=False, dashed=False):
    c = ACCENT if accent else MUTED
    m = "arrow-accent" if accent else "arrow"
    da = ' stroke-dasharray="5,4"' if dashed else ""
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{1.4 if accent else 1.2}"{da} marker-end="url(#{m})"/>'


def line(d):
    return f'<path d="{d}" fill="none" stroke="{MUTED}" stroke-width="1"/>'


def eyebrow(x, y, t):
    return f'<text x="{x}" y="{y}" fill="{MUTED}" font-family="{MONO}" font-size="9" letter-spacing=".16em">{t}</text>'


def legend(y, items):
    out = [f'<line x1="40" y1="{y}" x2="{W-40}" y2="{y}" stroke="rgba(45,49,66,.12)"/>', eyebrow(40, y + 24, "LEGEND")]
    x = 128
    for kind, text in items:
        s = STYLE[kind]
        dash = f' stroke-dasharray="{s["dash"]}"' if "dash" in s else ""
        out.append(f'<rect x="{x}" y="{y+14}" width="16" height="12" rx="2" fill="{s["fill"]}" stroke="{s["stroke"]}"{dash}/>'
                   f'<text x="{x+24}" y="{y+24}" fill="{MUTED}" font-family="{MONO}" font-size="9">{text}</text>')
        x += 40 + len(text) * 6
    return "\n".join(out)


def page(slug, title, desc, w, h, body):
    return f'''<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8"><title>{title}</title>
<link href="https://fonts.googleapis.com/css2?family=Geist:wght@400;600&family=Geist+Mono:wght@400;600&display=swap" rel="stylesheet">
<style>html,body{{margin:0;background:{PAPER}}}svg{{display:block;width:{w}px;height:{h}px}}</style></head><body>
<svg viewBox="0 0 {w} {h}" xmlns="http://www.w3.org/2000/svg" role="img" aria-labelledby="{slug}-title {slug}-desc">
<title id="{slug}-title">{title}</title><desc id="{slug}-desc">{desc}</desc>
<defs><pattern id="dots" width="22" height="22" patternUnits="userSpaceOnUse"><circle cx="1" cy="1" r=".9" fill="rgba(45,49,66,.10)"/></pattern>
<marker id="arrow" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0,8 3,0 6" fill="{MUTED}"/></marker>
<marker id="arrow-accent" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0,8 3,0 6" fill="{ACCENT}"/></marker></defs>
<rect width="{w}" height="{h}" fill="{PAPER}"/><rect width="{w}" height="{h}" fill="url(#dots)" opacity=".55"/>
{body}
</svg></body></html>'''


# ---------- 1. Agent team (org chart) ----------
W, H = 1140, 600
b = []
rows = {"YOU": 64, "ONE PER PROJECT": 164, "ONE PER STORY": 260, "ONE PER SLICE": 356, "SUB-AGENTS": 452}
for t, y in rows.items():
    b.append(eyebrow(40, y + 3, t))
b.append('<g transform="translate(100,0)">')
# connectors first
b.append(path("M 520 88 V 140"))
b.append(label(528, 118, "THAI OR ENGLISH"))
b.append(line("M 520 188 V 212 H 860 V 236"))
b.append(line("M 520 212 H 312 V 236"))
b.append(line("M 712 212 V 236"))
b.append(line("M 312 284 V 308 H 140 V 332"))
b.append(line("M 312 308 V 332"))
b.append(line("M 312 308 H 560 V 428"))
b.append(line("M 312 380 V 428"))
b.append(label(568, 404, "EVERY ROUND"))
b.append(label(320, 408, "OPTIONAL"))
# nodes
b.append(node(520, 64, 160, 48, "input", "Owner", "you"))
b.append(node(520, 164, 240, 48, "focal", "Orchestrator", "/ps-factory:run · routes work", "FRONT"))
b.append(node(312, 260, 200, 48, "backend", "Manager", "story: checkout", "STORY"))
b.append(node(712, 260, 168, 48, "backend", "Manager", "story: search", "STORY"))
b.append(node(860, 260, 104, 48, "optional", "…", "no limit"))
b.append(node(140, 356, 168, 48, "backend", "Lead Dev", "slice: cart totals", "PR"))
b.append(node(312, 356, 152, 48, "backend", "Lead Dev", "slice: coupons", "PR"))
b.append(node(312, 452, 152, 48, "optional", "Dev", "reads · edits files"))
b.append(node(560, 452, 200, 48, "optional", "QA", "fresh per Slice / Story check"))
b.append('</g>')
# footer rule strip
b.append(f'<rect x="40" y="500" width="{W-80}" height="36" rx="6" fill="rgba(45,49,66,.02)" stroke="rgba(45,49,66,.20)" stroke-dasharray="4,3"/>')
b.append(f'<text x="56" y="522" fill="{INK}" font-family="{SANS}" font-size="12" font-weight="600">Only the Orchestrator talks to you.</text>'
         f'<text x="276" y="522" fill="{MUTED}" font-family="{MONO}" font-size="9">Every role below it writes English · each Lead Dev gets its own workspace and pull request</text>')
b.append(legend(552, [("focal", "front door"), ("backend", "agent with its own workspace"), ("optional", "sub-agent or more of the same")]))
(OUT / "agent-team.html").write_text(page("agent-team", "ps-factory agent team",
    "Org chart: the owner talks to one Orchestrator, which runs a Manager per Story; each Manager runs a Lead Dev per Slice and spawns QA sub-agents, and a Lead Dev may spawn Dev sub-agents.", W, H, "\n".join(b)))

# ---------- 2. One Story (swimlane) ----------
W, H = 1200, 520
b = []
lanes = ["YOU", "ORCHESTRATOR", "MANAGER", "LEAD DEV", "QA"]
top, lh = 40, 80
for i in range(len(lanes) + 1):
    op = ".22" if i in (0, len(lanes)) else ".10"
    b.append(f'<line x1="40" y1="{top+i*lh}" x2="{W-40}" y2="{top+i*lh}" stroke="rgba(45,49,66,{op})"/>')
b.append(f'<line x1="160" y1="{top}" x2="160" y2="{top+len(lanes)*lh}" stroke="rgba(45,49,66,.22)"/>')
for i, t in enumerate(lanes):
    b.append(eyebrow(56, top + i * lh + 44, t))
cy = {l: top + i * lh + 40 for i, l in enumerate(lanes)}
X = [240, 380, 520, 660, 800, 940, 1080]
# repeat zone (behind everything)
b.append(f'<rect x="316" y="46" width="552" height="388" rx="6" fill="rgba(45,49,66,.025)" stroke="rgba(45,49,66,.25)" stroke-dasharray="4,3"/>')
b.append(f'<text x="328" y="64" fill="{MUTED}" font-family="{MONO}" font-size="8" letter-spacing=".16em">REPEAT PER SLICE</text>')
# arrows
y = cy
b.append(path(f"M 240 {y['YOU']+24} V {y['ORCHESTRATOR']-24}"))
b.append(path(f"M 240 {y['ORCHESTRATOR']+24} V {y['MANAGER']-24}"))
b.append(path(f"M 300 {y['MANAGER']} H 372 Q 380 {y['MANAGER']} 380 {y['MANAGER']+8} V {y['LEAD DEV']-24}"))
b.append(path(f"M 440 {y['LEAD DEV']} H 512 Q 520 {y['LEAD DEV']} 520 {y['LEAD DEV']+8} V {y['QA']-24}"))
b.append(path(f"M 460 {y['QA']} H 388 Q 380 {y['QA']} 380 {y['QA']-8} V {y['LEAD DEV']+24}", dashed=True))
b.append(path(f"M 580 {y['QA']} H 652 Q 660 {y['QA']} 660 {y['QA']-8} V {y['MANAGER']+24}"))
b.append(path(f"M 720 {y['MANAGER']} H 792 Q 800 {y['MANAGER']} 800 {y['MANAGER']-8} V {y['YOU']+24}"))
b.append(path(f"M 860 {y['YOU']} H 932 Q 940 {y['YOU']} 940 {y['YOU']+8} V {y['QA']-24}"))
b.append(path(f"M 1000 {y['QA']} H 1072 Q 1080 {y['QA']} 1080 {y['QA']-8} V {y['YOU']+24}", accent=True))
b.append(label(372, 372, "FAIL · FIX", anchor="end"))
b.append(label(668, 340, "PASS"))
b.append(label(808, 180, "AWAITING MERGE"))
b.append(label(948, 260, "ALL SLICES IN"))
b.append(label(1072, 180, "STORY-READY", color=ACCENT, anchor="end"))
# steps
b.append(node(240, y["YOU"], 120, 48, "input", "Describe work", "thai or english"))
b.append(node(240, y["ORCHESTRATOR"], 120, 48, "backend", "Route", "new or open Story"))
b.append(node(240, y["MANAGER"], 120, 48, "backend", "Plan Slices", "draft Story PR"))
b.append(node(380, y["LEAD DEV"], 120, 48, "backend", "Build Slice", "draft Slice PR"))
b.append(node(520, y["QA"], 120, 48, "backend", "Check Slice", "max 3 rounds"))
b.append(node(660, y["MANAGER"], 120, 48, "backend", "Mark ready", "wait for CI"))
b.append(node(800, y["YOU"], 120, 48, "backend", "Merge Slice PR", "into Story Branch"))
b.append(node(940, y["QA"], 120, 48, "backend", "Story QA", "whole Story"))
b.append(node(1080, y["YOU"], 120, 48, "focal", "Merge Story PR", "into Target"))
b.append(legend(452, [("backend", "step"), ("input", "you start it"), ("focal", "the one PR you review at the end")]))
b.append(f'<text x="40" y="508" fill="{MUTED}" font-family="{MONO}" font-size="9">Reports to you go through the Orchestrator. A Story QA failure becomes one more Slice; a one-Slice Story skips the Story Branch.</text>')
(OUT / "story-flow.html").write_text(page("story-flow", "How one Story runs",
    "Swimlane: the owner describes work, the Orchestrator routes it, the Manager plans Slices, each Lead Dev builds one and QA checks it until it passes, the owner merges Slice PRs, then the Story QA runs and the owner merges the Story PR.", W, H, "\n".join(b)))
print("ok")
