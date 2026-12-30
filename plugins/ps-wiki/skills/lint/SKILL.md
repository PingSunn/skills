---
name: lint
description: Health-check the user's ps-wiki (second brain) - broken links, frontmatter drift, oversized project pages, stale projects, contradictions. Use when the user asks to lint, clean up or check the wiki.
---

# /ps-wiki:lint

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`.

Read `<wiki>/SCHEMA.md` first; the checks follow its rules.

1. Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/lint.sh"` and show its report, grouped by check with file paths. It covers broken links, frontmatter missing required keys, unknown page types, project pages over 150 lines, stale active projects (90 days), near-duplicate page names, secret-looking patterns and `## Agent rules` sections over 40 lines. Knowledge pages without `sources` are listed as a warning, not a finding. It only reports, never prints a secret value, and exits 2 when the wiki directory does not exist (`--strict` makes findings exit 1).
2. Add the judgement checks the script cannot do:
   - **Project pages:** history, PR lists or dated entries on a page that should hold current state only.
   - **Contradictions:** facts that disagree between pages (read, do not guess).
   - **Frontmatter values:** allowed values per type, not just presence.

Fix only what the user approves; for a secret finding, tell the user to rotate it and do not repeat it. Then sync: `bash "${CLAUDE_PLUGIN_ROOT}/scripts/sync.sh" push 'lint: <one-line summary>'`.
