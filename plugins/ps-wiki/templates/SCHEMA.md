# Wiki — Schema

This repo is a personal second brain: an **LLM-maintained wiki** ([LLM-wiki pattern](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)). The owner curates sources and directs the work; the agent is the librarian — it does the reading, filing, cross-referencing and upkeep.

## The three layers

1. **`sources/`** — immutable raw material (clipped articles, papers, documents). Read them; never edit or delete them after saving.
2. **`wiki/`** — pages the agent creates and maintains. The owner reads; the agent writes.
3. **This file** — structure, conventions and operations. Change it only when the owner asks.

## Layout

```
<wiki>/
├── SCHEMA.md          # this schema
├── index.md           # catalog of every page — update on every create/ingest
├── log.md             # append-only chronicle of operations
├── inbox/             # Drafts waiting for Review (written by Capture)
├── sources/           # immutable raw sources: YYYY-MM-DD-slug.md
└── wiki/
    ├── agent-rules.md # Global agent rules: followed in every session
    ├── preferences.md # the owner's stack/tooling defaults
    ├── projects/      # one page per project — living context
    ├── concepts/      # topic pages distilled from sources
    ├── people/        # people and organizations
    ├── decisions/     # decisions worth keeping
    ├── lessons/       # mistakes made and how they were fixed
    └── syntheses/     # cross-source syntheses and filed answers
```

## Conventions

- **Filenames:** kebab-case. Sources: `YYYY-MM-DD-slug.md` (date saved).
- **Links:** plain Markdown links with paths relative to the current file, e.g. `[card](../projects/card.md)`; add `#heading-slug` for a section. A link must point at a file that exists; write a name in backticks when there is no page for it.
- **Reachability:** every wiki page is listed in `index.md`. An orphan page is a lint error.
- **Contradictions:** when a new fact conflicts with a page, do not overwrite silently — record it in a `> [!WARNING]` alert on that page and mention it in the log entry.
- **Style:** short pages that state facts and link out. Frontmatter `summary` is one sentence, written for the index.

## Frontmatter

Every page in `sources/` and `wiki/` carries frontmatter:

```yaml
type: project | concept | person | decision | lesson | synthesis | preference | source
summary: <one sentence>
created: YYYY-MM-DD
updated: YYYY-MM-DD   # bump on every edit
tags: []
```

| type | extra keys |
|---|---|
| `project` | `status: active \| paused \| maintenance \| done`, `repo` (local path; the plugin matches sessions to pages by it), `stack` (list), `deploy` |
| `source` | `url`, `author`, `published`, `status: unprocessed \| ingested`, `ingested` (date) |
| `decision` | `project` (relative link or `none`), `date` |
| `lesson` | `project` (relative link or `none`), `date`, `severity: minor \| moderate \| major` |

## Agent rules

**Global agent rules** live in `wiki/agent-rules.md`: standing instructions for every session in every project. `~/.claude/CLAUDE.md` imports it (`@~/<wiki>/wiki/agent-rules.md`, written by `setup.sh rules`), so no hook size cap applies. Keep it vendor-neutral Markdown. Edit it only when the owner asks; "remember this for all projects" counts as asking.

**Project agent rules:** a project page may carry a `## Agent rules` section: standing instructions for how agents work on that project (commands to run, things never to do, conventions). SessionStart loads the whole section into every session in that project, up to 10,000 characters. Keep it short, under 40 lines, one rule per bullet, and put anything longer in a normal section of the page.

## Inbox and Drafts

`inbox/` holds Drafts: candidate changes to the wiki proposed by a Capture. A Draft never changes a Page by itself; Review promotes it into its target Page and removes it from `inbox/`.

File: `inbox/YYYY-MM-DD-<sid8>-<n>.md` (`<sid8>` is the first 8 characters of the session id, `<n>` a counter within that session).

```markdown
---
kind: decision | lesson | project-update | fact | agent-rule
target: wiki/projects/example.md
session: <session id>
created: YYYY-MM-DD
---

<the proposed text, ready to paste into the target page>

> evidence: "<short quote from the session>"
```

SessionStart tells the owner how many Drafts wait. Promote them with `/ps-wiki:review`.

## Supersede

Do not delete a fact or page that is no longer true. Mark it `status: superseded` in its frontmatter and add `superseded_by: <relative link to the replacement>`; keep the page and mention it in the log entry.

A single fact inside a page is superseded by striking it through and adding a note on the same line: `~~old fact~~ (superseded YYYY-MM-DD by [new fact](relative-link))`. Keep the struck text; link to the page or section that holds the replacement.

## Operations

- **Ingest:** save the raw copy to `sources/` (`status: unprocessed`), update or create the wiki pages it touches with links both ways, set `status: ingested`, update `index.md`, append `log.md`.
- **Query:** search `index.md` then pages; answer with links; say when the wiki has nothing; offer to file real syntheses under `wiki/syntheses/`.
- **Lint:** broken links, orphans, frontmatter drift, stale `updated`, sources stuck `unprocessed`, contradictions. Report, then fix what the owner approves.
- **Project update:** after significant work, update `wiki/projects/<name>.md` (or `wiki/projects/<group>/<name>.md` when projects are grouped, e.g. by client) and append `log.md`.
- **Lesson:** one short page per mistake: what went wrong, the rule next time, why.

## log.md format

Append-only, newest at the bottom. Links are relative to the repo root.

```markdown
## [YYYY-MM-DD] ingest | Article Title
- saved [article-title](sources/2026-01-01-article-title.md); created [some-concept](wiki/concepts/some-concept.md)
```

Prefixes: `ingest` | `create` | `update` | `lint` | `decision` | `lesson`.

## Write-back policy

- **Do silently:** append `log.md`, update existing pages and `index.md`, and whatever an explicit request implies.
- **Ask first:** new pages the owner did not ask for, new top-level folders, any edit to `wiki/preferences.md` or `wiki/agent-rules.md` the owner did not ask for, deleting or merging pages, changing this schema.

## Git

The ps-wiki plugin owns the history: it pulls on session start, commits on Stop, pushes on session end, and a background job syncs every 15 minutes. Never commit or push here yourself.
