---
name: log
description: Write to the user's knowledge base in Notion (Agent Brain, their second brain) - decisions, lessons learned, facts to remember, a project's current state. Use when the user says "remember this", "จำไว้", "log this lesson", gives something to keep, or when a project's state changed (milestone, deploy).
---

# /ps-wiki:log

Addresses are in `${PS_WIKI_STATE:-$HOME/.pingsunn-kit/ps-wiki}/config.json`: `brain_page`, `projects` and `knowledge` (data sources), `global_page`, `rules_dir`. Fetch `brain_page` first and follow its rules. Find pages with `notion-search` (limit it with `data_source_url`) and `notion-fetch`; do not use `notion-query-data-sources`.

Pick what it is:

- **Project state** (milestone, deploy, status change): edit the project's page in Projects & Systems. Fetch it again just before the edit, replace what is no longer true instead of adding a dated entry, and change nothing next to it. Skip PR numbers and progress; git and the tracker have those.
- **Decision, lesson or fact** worth keeping: search Knowledge for the same thing first. If a page covers it, update that page; otherwise create one with Name, Summary, Type (Lesson, Decision, Guide or Person; empty when none fits), Related to (the project's page, or `global_page`) and Source (`session <first 8 characters of ${CLAUDE_SESSION_ID}>`, plus `owner` when the user said it). A lesson says what went wrong, the rule next time and why.
  Status is Current with today's date in Verified only when the user stated or approved it, or Source names an independent check. Otherwise it is Unverified.
- **No longer true:** set the old entry's Status to Superseded and link the new one in it. Do not delete it.
- **Standing instruction** ("always/never do X"): never in Notion. Only when the user asked for it, add a bullet to `<rules_dir>/agent-rules.md` (every project) or to `## Agent rules` in `<rules_dir>/projects/<name>.md` (one project; create the file if missing, with a `repo: <local path>` frontmatter line when the repo folder has another name). A default to confirm goes to `<rules_dir>/preferences.md`, with the user's explicit OK. That folder is in a git repo: follow its own rules to commit, and say that the other machines get the change after they pull it.

Never store a password, token or key; say where it lives. Ask before creating a page the user did not ask for. If a Notion write fails, say so and keep the text in your reply. Finish with one line that links the pages touched.
