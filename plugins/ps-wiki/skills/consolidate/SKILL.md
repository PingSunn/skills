---
name: consolidate
description: Upkeep of the user's knowledge base in Notion (Agent Brain) - go through Unverified captures, duplicates and stale entries, and review the proposed rules with the user. Use only when the user or a scheduled run asks to consolidate or to review proposed rules.
---

# /ps-wiki:consolidate

Addresses are in `${PS_WIKI_STATE:-$HOME/.pingsunn-kit/ps-wiki}/config.json`. Fetch `brain_page` first and follow its rules. Use `notion-search` and `notion-fetch`, not `notion-query-data-sources`.

1. **Collect.** Search Knowledge (`data_source_url` = `knowledge`) for recent entries, by topic and by project, and fetch the ones that may overlap. Search returns the best matches, not every row, so say that the review may have missed some. Read `proposed-rules.md` in the state folder that holds `config.json`; each machine has its own.
2. **Report,** one line each with a link: Unverified entries worth approving, entries that say the same thing, entries that are no longer true, and the proposed rules. When the request says `report only`, stop here and write nothing.
3. **Ask** the user about them. Change only what they approve:
   - approved entry: Status Current, Verified today
   - duplicate: move what is missing into the better entry, then set the other to Superseded with a link to it
   - no longer true: Superseded, with a link to the replacement
   - approved rule: add it to `<rules_dir>/agent-rules.md`, or `## Agent rules` in `<rules_dir>/projects/<name>.md`, then delete its line in `proposed-rules.md`; a rejected one only loses its line

Never delete a Notion page. Fetch a page again just before editing it.
