---
name: log
description: Write to the user's ps-wiki (second brain) - decisions, lessons learned, facts to remember, a project's current state. Use when the user says "remember this", "จำไว้", "log this lesson", gives something to keep, or when a project's state changed (milestone, deploy).
---

# /ps-wiki:log

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`. Read `<wiki>/SCHEMA.md` for page types and frontmatter.

Pick what it is:

- **Project state** (milestone, deploy, status change): update the project page, `wiki/projects/<name>.md` or `wiki/projects/<group>/<name>.md`, and bump `updated`. Replace what is no longer true instead of adding a dated entry, and keep the page under about 150 lines. Skip PR numbers and progress; git and the tracker have those.
- **Decision** worth keeping beyond one project: a `wiki/decisions/` page.
- **Lesson** (a mistake and its fix or rule): search `wiki/lessons/` first. If a page covers it, update that page; otherwise create one, short: what went wrong, the rule next time, why it happened. Add this session to its `sessions` list; the id is the first 8 characters of `${CLAUDE_SESSION_ID}`.
- **Standing instruction for every project** ("remember this globally"): a bullet in `wiki/agent-rules.md` (Global agent rules), only when the user asked for it.
- **Standing instruction** for one project ("always/never do X here"): a bullet in the `## Agent rules` section of its project page; create the section if missing. Keep it short.
- **Fact or preference** the user asked to remember, including the point of an article or link: the page it belongs on, with the URL if there is one. Never edit `wiki/preferences.md` without the user's explicit OK.

A new decision, concept, hardware or person page gets `sources` and `verified`, as SCHEMA says.

If the page has bullets under `## Captured`, fold them into the text while you are there, as SCHEMA says.

Small updates to existing pages go in silently. Ask before creating a page the user did not ask for, unless they asked you to remember or log it.

Then sync, with one line that says what changed; it becomes the commit message:

`bash "${CLAUDE_PLUGIN_ROOT}/scripts/sync.sh" push '<one-line summary>'`

Never edit `index.md` (the sync generates it) or `log.md` (a frozen archive), and never run `git commit` or `git push` in the wiki. Finish with one line naming the pages touched.
