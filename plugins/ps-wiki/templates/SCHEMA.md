# Wiki — Schema

This repo is a personal second brain: an **LLM-maintained wiki** ([LLM-wiki pattern](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)). The owner directs the work; the agent is the librarian: it does the filing, cross-referencing and upkeep.

## Layout

```
<wiki>/
├── SCHEMA.md          # this schema; change it only when the owner asks
├── index.md           # catalog of every page, generated on every sync; never edit it
├── proposed-rules.md  # rule candidates waiting for the owner
└── wiki/
    ├── agent-rules.md # Global agent rules: followed in every session
    ├── preferences.md # the owner's stack/tooling defaults
    ├── projects/      # one page per project: its current state
    ├── hardware/      # devices and network
    ├── decisions/     # decisions worth keeping beyond one project
    └── lessons/       # mistakes made and the rule for next time
```

## Conventions

- **Knowledge only:** this repo holds knowledge only. A deliverable or working files live in their own repo or folder, and the project page links to it.
- **Filenames:** kebab-case.
- **Links:** plain Markdown links with paths relative to the current file, e.g. `[card](../projects/card.md)`; add `#heading-slug` for a section. A link must point at a file that exists; write a name in backticks when there is no page for it.
- **Contradictions:** when a new fact conflicts with a page, do not overwrite silently — record it in a `> [!WARNING]` alert on that page.
- **Style:** short pages that state facts and link out. History lives in git, not on the page. Frontmatter `summary` is one sentence, written for the index.

## Frontmatter

Every page in `wiki/` carries frontmatter:

```yaml
type: project | hardware | decision | lesson | preference   # preference: agent-rules.md and preferences.md
summary: <one sentence>
created: YYYY-MM-DD
updated: YYYY-MM-DD   # bump on every edit
tags: []
```

| type | extra keys |
|---|---|
| `project` | `status: active \| paused \| maintenance \| done`, `repo` (local path; the plugin matches sessions to pages by it), `stack` (list), `deploy` |
| `hardware` | `role`, `os`, `ip`, `location`, `status: active \| retired` |
| `decision` | `project` (relative link or `none`), `date` |
| `lesson` | `project` (relative link or `none`), `date`, `severity: minor \| moderate \| major`, `sessions` (list of the 8-character session ids it came up in) |

Knowledge pages (`concept`, `decision`, `hardware`, `person`) also carry `sources` (a list of where the facts came from: a URL, a file or repo path, `session <sid8>`, or `owner` when the owner stated it) and `verified: YYYY-MM-DD` (the last date the page was checked against its sources). Lessons use `sessions` as their source; project pages carry neither key. Existing pages are not backfilled.

## Agent rules

**Global agent rules** live in `wiki/agent-rules.md`: standing instructions for every session in every project. `~/.claude/CLAUDE.md` imports it (`@~/<wiki>/wiki/agent-rules.md`, written by `setup.sh rules`), so no hook size cap applies. Keep it vendor-neutral Markdown. Edit it only when the owner asks; "remember this for all projects" counts as asking.

**Project agent rules:** a project page may carry a `## Agent rules` section: standing instructions for how agents work on that project (commands to run, things never to do, conventions). SessionStart loads the whole section into every session in that project, up to 10,000 characters. Keep it short, under 40 lines, one rule per bullet, and put anything longer in a normal section of the page.

## Project pages

A project page holds the current state only: what it is, where it runs, what is in progress, constraints and open questions. Keep it under about 150 lines. Replace what changed instead of adding a dated entry; no changelog, no PR list.

## Capture

When a session ends, or is compacted, a Capture writes its lessons, decisions and facts straight into the wiki as one commit. Undo one with `git revert`.

- On an existing page it adds a bullet under `## Captured`: `- YYYY-MM-DD (session <sid8>): <text>`. Whoever next edits the page folds these bullets into the text; on a lesson page the session id moves to `sessions`.
- It creates pages only under `wiki/lessons/` and `wiki/decisions/`.
- A rule candidate goes to `proposed-rules.md` as `- YYYY-MM-DD (session <sid8>) for <target page>: <rule> Evidence: "<quote>"`. No rule takes effect until the owner approves it.

## Supersede

Do not delete a decision, a lesson or a fact in them that is no longer true. Mark it `status: superseded` in its frontmatter and add `superseded_by: <relative link to the replacement>`; keep the page. Project pages are the exception: replace outdated state, git keeps the old text.

A single fact inside a page is superseded by striking it through and adding a note on the same line: `~~old fact~~ (superseded YYYY-MM-DD by [new fact](relative-link))`. Keep the struck text; link to the page or section that holds the replacement.

## Operations

- **Query:** search the pages; answer with links; say when the wiki has nothing.
- **Project update:** when a project's current state changed, update `wiki/projects/<name>.md` (or `wiki/projects/<group>/<name>.md` when projects are grouped, e.g. by client).
- **Lesson:** one short page per mistake: what went wrong, the rule next time, why.
- **Lint:** broken links, frontmatter drift, oversized project pages, contradictions. Report, then fix what the owner approves.
- **Consolidation:** weekly. Merge duplicate lessons and supersede stale ones. One commit, one short summary.

## Write-back policy

- **Do silently:** update existing pages, whatever an explicit request implies, and the lesson merges and supersedes of a Consolidation.
- **Ask first:** new pages the owner did not ask for, new top-level folders, any edit to `wiki/preferences.md` or `wiki/agent-rules.md` the owner did not ask for, deleting pages, changing this schema.

## Git

The ps-wiki plugin owns the history: it pulls on session start, commits and pushes on session end, and a background job syncs every 15 minutes. Never run `git commit` or `git push` here yourself. The history is the log: the ps-wiki skills pass the plugin's `sync.sh` a one-line summary for the commit message.
