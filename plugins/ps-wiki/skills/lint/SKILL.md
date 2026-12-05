---
name: lint
description: Health-check the user's ps-wiki (second brain) - broken links, pages missing from index.md, stale updated dates, sources stuck unprocessed, frontmatter drift, contradictions. Use when the user asks to lint, clean up or check the wiki.
---

# /ps-wiki:lint

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`.

Read `<wiki>/SCHEMA.md` first; the checks follow its rules.

1. **Broken links:** run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/check-links.sh"` and list every link whose target file is missing.
2. **Orphans:** every page under `wiki/` must be listed in `index.md`.
3. **Frontmatter:** keys and allowed values per type, as the schema lists them.
4. **Staleness:** `updated` older than the newest log entry that names the page.
5. **Sources:** any `status: unprocessed`.
6. **Contradictions:** facts that disagree between pages (read, do not guess).

Report findings grouped by check, each with the file path. Fix only what the user approves; then update `index.md` and append a `lint` entry to `log.md`.
