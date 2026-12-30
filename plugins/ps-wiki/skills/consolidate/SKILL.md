---
name: consolidate
description: Weekly upkeep of the user's ps-wiki (second brain) - merge duplicate lessons, mark stale ones superseded, fold captured notes into their pages, and go through proposed-rules.md with the user. Use only when the user or a scheduled run asks to consolidate the wiki or to review proposed rules.
---

# /ps-wiki:consolidate

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`.

**Report only:** when the request says `report only`, never run `sync.sh` (its `pull` also commits), read `<wiki>/SCHEMA.md`, do step 1 and write nothing. Then report what you would merge, supersede and fold (page paths, one line each) and the rule candidates waiting in `proposed-rules.md`, and stop.

Otherwise run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/sync.sh" pull`, then read `<wiki>/SCHEMA.md`.

## 1. Decide

Read every page in `<wiki>/wiki/lessons/` that is not `status: superseded`, every page with a `## Captured` section (`rg -l '^## Captured' <wiki>/wiki`), and `<wiki>/proposed-rules.md`. Decide all changes before writing any.

- **Duplicates:** two lessons with the same cause and the same rule. Keep the clearer page, move over any fact and `sessions` id only the other has, and supersede the other. Lessons that share only a topic are not duplicates.
- **Stale:** a lesson whose tool, project or setup is gone or was replaced, shown by another wiki page or by the code. Supersede it and say why in one line on the page. Age alone is not staleness; when unsure, leave it.
- **Captured bullets:** fold each into the page's text and remove the bullet. On a lesson page, add its session id to `sessions`; a lesson with no `sessions` list predates it, so start the list with `unknown`. A bullet that contradicts the page follows the Contradictions rule in SCHEMA.

Never delete a page, and never append to `log.md` (a frozen archive). Never edit `wiki/agent-rules.md`, `wiki/preferences.md` or an `## Agent rules` section in this step.

## 2. Write and commit once

Write all the changes, bump `updated` on each edited page, then run:

`bash "${CLAUDE_PLUGIN_ROOT}/scripts/sync.sh" push 'consolidate: merged N, superseded N'`

If nothing qualified, change nothing and say so.

## 3. Rule candidates, only when the user is present

In a scheduled run, skip this step. Otherwise show the lines of `proposed-rules.md` in one AskUserQuestion panel (multi-select, the ones to approve; split into more questions past 4 lines). Add each approved rule as a bullet to its target page, delete the approved and the rejected lines, leave the unanswered ones, and sync again with a one-line summary.

## 4. Report

At most five lines: lessons merged, lessons superseded, how many rule candidates wait, and project pages over 150 lines (`bash "${CLAUDE_PLUGIN_ROOT}/scripts/lint.sh"` lists them; do not trim them here).
