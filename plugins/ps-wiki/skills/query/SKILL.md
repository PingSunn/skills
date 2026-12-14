---
name: query
description: Answer a question from the user's ps-wiki (second brain) with citations to wiki pages. Use when the user asks about their projects, past decisions, lessons, hardware, preferences or anything they may have recorded before.
---

# /ps-wiki:query

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`.

1. Search with `rg` first, over `<wiki>/wiki/` (use `grep -rniE` only if `rg` is missing):
   - first the question's keywords against summaries and headings: `rg -n -i --glob '*.md' '^(summary:|#+ ).*(<kw1>|<kw2>)' <wiki>/wiki`, then
   - content matches with filenames: `rg -n -i --glob '*.md' '<kw1>|<kw2>' <wiki>/wiki`.
   Try synonyms and the other language the user may have written in before concluding nothing matches.
   Read `<wiki>/index.md` only when the search finds nothing. Read whole pages only for the hits.
   Skip pages marked `status: superseded` and facts struck through as `~~...~~ (superseded ... by ...)` unless the user asks about history; if you use one, say it is superseded and link its `superseded_by` page or the link in its superseded note.
2. Answer with links to the pages you used, in the link style `SCHEMA.md` sets.
3. Say plainly when the wiki has nothing on it; do not fill the gap from memory as if it came from the wiki.
4. If the answer needed real synthesis across several pages, offer to file it under `wiki/syntheses/`. Create it only on a yes, then update `index.md` and `log.md`.

Read-only unless the user says yes to filing.
