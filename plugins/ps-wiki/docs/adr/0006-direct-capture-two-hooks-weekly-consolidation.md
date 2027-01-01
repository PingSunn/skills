# 0006 — Capture writes straight to pages; only rules wait for Ping

Partly superseded by [ADR 0009](0009-notion-is-the-knowledge-base.md): Captures write to Notion.

**Context.** Two weeks of use on the live wiki showed that review did not happen one Draft at a time: 55 Drafts arrived in 15 days, were cleared in two sittings, and 21 were waiting, 11 of them project updates that repeated `log.md`. `log.md` had passed 1 MB and duplicated the git history. Project pages had grown into logs of up to 96 KB while SessionStart told every session to read the full page. Four of the six hooks only reminded the agent.

**Decision.**

- A Capture writes lessons, decisions and facts straight into the Wiki as one commit, and never project updates. `git revert` is the undo. The script still does the writing, not the model: it adds a one-line bullet under `## Captured` on an existing Page, and creates Pages only in `wiki/lessons/` and `wiki/decisions/`. Captured text therefore never lands in an `## Agent rules` section, which SessionStart loads into every session.
- Rule candidates are the only thing that waits for Ping, in one `proposed-rules.md`.
- `log.md` is a frozen archive. `sync.sh` takes a one-line summary for the commit message and otherwise names the changed Pages.
- Two hooks remain. SessionEnd starts the Capture, commits and pushes. SessionStart pulls, loads context and, when its source is `compact`, starts a Capture. That replaces PreCompact: one Capture reads at most the last 120,000 characters, so a long session captured only at its end would lose its early parts. The commit on Stop is covered by SessionEnd, the skills' own `sync.sh` call and the 15-minute job.
- `index.md` is generated from frontmatter on every sync. It is `merge=union` and rebuilt after a rebase, so two machines cannot conflict on it.
- Project pages hold current state only, about 150 lines. Page types are project, hardware, decision, lesson and preference.
- A weekly Consolidation merges duplicate lessons, supersedes stale ones and proposes a rule when a lesson has two or more session ids. Lessons carry a `sessions` list so that recurrence can be counted.

This supersedes the Inbox, Draft and Review parts of [ADR 0003](0003-capture-drafts-into-inbox.md), the PreCompact trigger and Draft files of [ADR 0004](0004-capture-runs-as-guarded-detached-worker.md), and the commit on Stop in [ADR 0001](0001-plugin-owns-git-sync.md).

**Considered options.** Keep the Inbox with a better review flow (the backlog was the problem, not the panel). Capture only on an explicit "remember this" (no trigger for corrections nobody thinks to save; the fallback if direct writes prove noisy). Let the extractor edit page text itself (write tools for an unattended model, and no guard on Agent rules). Generate `index.md` only on request (it would drift again).
