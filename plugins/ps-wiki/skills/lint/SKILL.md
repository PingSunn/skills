---
name: lint
description: Health-check the user's ps-wiki (second brain) - broken links, pages missing from index.md, stale updated dates, sources stuck unprocessed, frontmatter drift, contradictions. Use when the user asks to lint, clean up or check the wiki.
---

# /ps-wiki:lint

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`.

Read `<wiki>/SCHEMA.md` first; the checks follow its rules.

1. Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/lint.sh"` and show its report, grouped by check with file paths. It covers broken links, pages missing from `index.md`, frontmatter missing required keys, stale active projects (90 days), near-duplicate page names, secret-looking patterns, Drafts older than 14 days and `## Agent rules` sections over 40 lines. It only reports, never prints a secret value, and exits 2 when the wiki directory does not exist (`--strict` makes findings exit 1).
2. Add the judgement checks the script cannot do:
   - **Sources:** any `status: unprocessed` source that no page links to (stuck, not just recent).
   - **Staleness:** `updated` older than the newest `log.md` entry that names the page.
   - **Contradictions:** facts that disagree between pages (read, do not guess).
   - **Frontmatter values:** allowed values per type, not just presence.

Fix only what the user approves; for a secret finding, tell the user to rotate it and do not repeat it. Then update `index.md` and append a `lint` entry to `log.md`.
