"""Generate the ps-factory README diagrams (diagram-design default skin).

Regenerate from the repo root:
  python3 docs/ps-factory/diagrams.py docs/ps-factory
  chrome --headless=new --hide-scrollbars --force-device-scale-factor=2 --virtual-time-budget=8000 \
    --window-size=1140,504 --screenshot=docs/ps-factory/agent-team.png file://$PWD/docs/ps-factory/agent-team.html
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
W, H = 1140, 504
b = []
rows = {"YOU": 64, "ONE PER CHAT": 164, "ONE PER STORY": 260, "SUB-AGENTS": 356}
for t, y in rows.items():
    b.append(eyebrow(40, y + 3, t))
b.append('<g transform="translate(100,0)">')
# connectors first
b.append(path("M 520 88 V 140"))
b.append(label(528, 118, "THAI OR ENGLISH"))
b.append(line("M 520 188 V 212 H 960 V 236"))
b.append(line("M 520 212 H 312 V 236"))
b.append(line("M 600 212 V 236"))
b.append(line("M 800 212 V 236"))
b.append(line("M 312 284 V 308 H 200 V 332"))
b.append(line("M 312 308 H 424 V 332"))
b.append(label(208, 324, "OPTIONAL"))
b.append(label(432, 324, "EVERY ROUND"))
# nodes
b.append(node(520, 64, 160, 48, "input", "Owner", "you · merge every PR"))
b.append(node(520, 164, 240, 48, "focal", "Orchestrator", "/ps-factory:run · session or bot", "FRONT"))
b.append(node(312, 260, 200, 48, "backend", "Story Lead", "story: checkout", "PR"))
b.append(node(600, 260, 168, 48, "backend", "Story Lead", "story: search", "PR"))
b.append(node(800, 260, 168, 48, "optional", "Final QA", "Slices or money"))
b.append(node(960, 260, 104, 48, "optional", "…", "2 at a time"))
b.append(node(200, 356, 168, 48, "optional", "Dev", "parallel parts"))
b.append(node(424, 356, 168, 48, "optional", "QA", "fresh · fixed brief"))
b.append('</g>')
# footer rule strip
b.append(f'<rect x="40" y="404" width="{W-80}" height="36" rx="6" fill="rgba(45,49,66,.02)" stroke="rgba(45,49,66,.20)" stroke-dasharray="4,3"/>')
b.append(f'<text x="56" y="426" fill="{INK}" font-family="{SANS}" font-size="12" font-weight="600">Only the Orchestrator talks to you.</text>'
         f'<text x="276" y="426" fill="{MUTED}" font-family="{MONO}" font-size="9">Each Story Lead builds in its own workspace on feat/&lt;story&gt; · its questions reach the Orchestrator directly</text>')
b.append(legend(456, [("focal", "front door"), ("backend", "agent with its own workspace"), ("optional", "only when needed, or a sub-agent")]))
(OUT / "agent-team.html").write_text(page("agent-team", "ps-factory agent team",
    "Org chart: the owner talks to one Orchestrator, which starts a Story Lead per Story and, for a Story with Slices or money, a Final QA; each Story Lead may spawn Dev sub-agents and spawns a fresh QA per round.", W, H, "\n".join(b)))

# ---------- 2. One Story (swimlane) ----------
W, H = 1200, 520
b = []
lanes = ["YOU", "ORCHESTRATOR", "STORY LEAD", "QA", "CI"]
top, lh = 40, 80
for i in range(len(lanes) + 1):
    op = ".22" if i in (0, len(lanes)) else ".10"
    b.append(f'<line x1="40" y1="{top+i*lh}" x2="{W-40}" y2="{top+i*lh}" stroke="rgba(45,49,66,{op})"/>')
b.append(f'<line x1="160" y1="{top}" x2="160" y2="{top+len(lanes)*lh}" stroke="rgba(45,49,66,.22)"/>')
for i, t in enumerate(lanes):
    b.append(eyebrow(56, top + i * lh + 44, t))
y = {l: top + i * lh + 40 for i, l in enumerate(lanes)}
# at-the-same-time zone (behind everything)
b.append(f'<rect x="556" y="{y["QA"]-36}" width="208" height="152" rx="6" fill="rgba(45,49,66,.025)" stroke="rgba(45,49,66,.25)" stroke-dasharray="4,3"/>')
b.append(f'<text x="660" y="{y["QA"]+43}" fill="{MUTED}" font-family="{MONO}" font-size="8" letter-spacing=".16em" text-anchor="middle">AT THE SAME TIME</text>')
# arrows
b.append(path(f"M 240 {y['YOU']+24} V {y['ORCHESTRATOR']-24}"))
b.append(path(f"M 240 {y['ORCHESTRATOR']+24} V {y['STORY LEAD']-24}"))
b.append(path(f"M 300 {y['STORY LEAD']} H 380"))
b.append(path(f"M 500 {y['STORY LEAD']} H 652 Q 660 {y['STORY LEAD']} 660 {y['STORY LEAD']+8} V {y['QA']-24}"))
b.append(path(f"M 520 {y['STORY LEAD']} V {y['CI']-8} Q 520 {y['CI']} 528 {y['CI']} H 600"))
b.append(path(f"M 600 {y['QA']} H 448 Q 440 {y['QA']} 440 {y['QA']-8} V {y['STORY LEAD']+24}", dashed=True))
b.append(path(f"M 720 {y['QA']} H 852 Q 860 {y['QA']} 860 {y['QA']-8} V {y['ORCHESTRATOR']+24}"))
b.append(line(f"M 720 {y['CI']} H 852 Q 860 {y['CI']} 860 {y['CI']-8} V {y['QA']-8}"))
b.append(path(f"M 920 {y['ORCHESTRATOR']} H 1052 Q 1060 {y['ORCHESTRATOR']} 1060 {y['ORCHESTRATOR']-8} V {y['YOU']+24}", accent=True))
b.append(label(448, 316, "FAIL · FIX"))
b.append(label(868, 260, "BOTH PASS"))
b.append(label(1052, 144, "READY", color=ACCENT, anchor="end"))
# steps
b.append(node(240, y["YOU"], 120, 48, "input", "Describe work", "thai or english"))
b.append(node(240, y["ORCHESTRATOR"], 120, 48, "backend", "Route", "new or open Story"))
b.append(node(240, y["STORY LEAD"], 120, 48, "backend", "Plan", "asks if unclear"))
b.append(node(440, y["STORY LEAD"], 120, 48, "backend", "Build", "opens the PR"))
b.append(node(660, y["QA"], 120, 48, "backend", "Check", "max 3 rounds"))
b.append(node(660, y["CI"], 120, 48, "backend", "CI", "on the open PR"))
b.append(node(860, y["ORCHESTRATOR"], 120, 48, "backend", "Tell you once", "with the link"))
b.append(node(1060, y["YOU"], 120, 48, "focal", "Review, merge", "into Target"))
b.append(legend(452, [("backend", "step"), ("input", "you start it"), ("focal", "you merge every PR")]))
b.append(f'<text x="40" y="508" fill="{MUTED}" font-family="{MONO}" font-size="9">A Story that spans repos or has parallel parts is split into Slices, each with its own PR, and gets a Final QA of the whole.</text>')
(OUT / "story-flow.html").write_text(page("story-flow", "How one Story runs",
    "Swimlane: the owner describes work, the Orchestrator routes it, the Story Lead plans, builds and opens a pull request, QA and CI check it at the same time and failures go back to the Story Lead; when both pass the Orchestrator tells the owner once, and the owner reviews and merges.", W, H, "\n".join(b)))
print("ok")
