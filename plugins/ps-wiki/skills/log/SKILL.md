---
name: log
description: Write work back to the user's ps-wiki (second brain) - project updates, decisions, lessons learned, deploys, milestones. Use after significant work, when a ps-wiki hook flags a milestone, or when the user says "remember this", "จำไว้", "log this lesson".
---

# /ps-wiki:log

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`. Read `<wiki>/SCHEMA.md` for page types, frontmatter and the `log.md` format.

Pick what the work is:

- **Project update** (feature done, milestone, deploy, status change): update the project page, `wiki/projects/<name>.md` or `wiki/projects/<group>/<name>.md`, (status, what changed, decisions) and bump `updated`.
- **Decision** worth keeping beyond one project: a `wiki/decisions/` page.
- **Lesson** (a mistake and its fix or rule): a `wiki/lessons/` page, short: what went wrong, the rule next time, why it happened.
- **Standing instruction for every project** ("remember this globally"): a bullet in `wiki/agent-rules.md` (Global agent rules), only when the user asked for it.
- **Standing instruction** for one project ("always/never do X here"): a bullet in the `## Agent rules` section of its project page; create the section if missing. Keep it short.
- **Fact or preference** the user asked to remember: the page it belongs on. Never edit `wiki/preferences.md` without the user's explicit OK.

Then append one entry to `<wiki>/log.md` (newest at the bottom, never rewrite old entries) and add any new page to `index.md`.

Small updates to existing pages go in silently. Ask before creating a page the user did not ask for, unless they asked you to remember or log it. Do not commit or push; the hooks sync the wiki. Finish with one line naming the pages touched.
