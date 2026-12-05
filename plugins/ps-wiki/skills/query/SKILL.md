---
name: query
description: Answer a question from the user's ps-wiki (second brain) with citations to wiki pages. Use when the user asks about their projects, past decisions, lessons, hardware, preferences or anything they may have recorded before.
---

# /ps-wiki:query

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`.

1. Start from `<wiki>/index.md`, then read the pages it points to. Use `grep -ril` over `<wiki>/wiki` when the index is not enough.
2. Answer with links to the pages you used, in the link style `SCHEMA.md` sets.
3. Say plainly when the wiki has nothing on it; do not fill the gap from memory as if it came from the wiki.
4. If the answer needed real synthesis across several pages, offer to file it under `wiki/syntheses/`. Create it only on a yes, then update `index.md` and `log.md`.

Read-only unless the user says yes to filing.
