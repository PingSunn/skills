# 0002 — Schema lives in the wiki; plain Markdown links

Superseded by [ADR 0009](0009-notion-is-the-knowledge-base.md).

**Context.** The plugin repo is public; the wiki is private and specific to one person. Obsidian is no longer used to read or edit the wiki.

**Decision.** The wiki's rules stay in the wiki as `SCHEMA.md`. Skills read it at run time, and SessionStart injects it only when the session runs inside the wiki. The plugin carries no personal data; the wiki path comes from `PS_WIKI_DIR` (default `~/ps-wiki`). Pages link with relative Markdown links and use GitHub alert syntax, so they render on GitHub and in any editor; `convert-wikilinks.py` migrates an Obsidian vault and `check-links.sh` guards against broken links.

**Considered options.** Keep the schema as the wiki's `CLAUDE.md` (auto-loads only when cwd is the wiki, ties the name to one tool); move the schema into the plugin (personal rules in a public repo, every schema change needs a plugin release); keep `[[wikilinks]]` (unclickable outside Obsidian).
