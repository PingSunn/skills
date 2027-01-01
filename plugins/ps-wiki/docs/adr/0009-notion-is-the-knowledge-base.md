# 0009 — Notion holds the knowledge; rules are files in a setup repo

Supersedes ADRs [0001](0001-plugin-owns-git-sync.md), [0002](0002-schema-in-wiki-plain-markdown.md), [0003](0003-capture-drafts-into-inbox.md), [0005](0005-global-agent-rules-in-wiki-loaded-by-import.md) (the place, not the import) and [0006](0006-direct-capture-two-hooks-weekly-consolidation.md) (the target, not the two hooks). [0004](0004-capture-runs-as-guarded-detached-worker.md) and [0008](0008-background-job-owns-capture-and-sync.md) still hold for the Capture; the git sync in them is gone.

**Context.** The wiki was a git repo on every machine. Each one had to pull, push and sometimes resolve conflicts, and a machine that was stuck kept reading old text.

**Decision.** Lessons, decisions, facts and project pages live in Notion. Standing rules and preferences stay files, because they must load into every session without a network call and must not be editable by an unattended Capture. Page addresses and the rules folder come from a local `config.json`, since this repo is public.

SessionStart makes no git or network call. A Capture turns the transcript into at most 3 entries per session in a local queue; a second unattended `claude -p`, which may only search, fetch and create pages in Notion, writes them as Unverified. An entry leaves the queue only when a Notion tool result in that run's output shows the created page or the page that already says it, not when the model says so. Sent Source keys are kept in a local file, because Notion search lags behind a fresh write. Written entries move to a local folder instead of being deleted, so a wrong "already there" loses nothing. A session that was ever in a folder where that folder, its repo root or a parent denies `mcp__claude_ai_Notion` is never captured: the background run happens outside that folder, so the deny rule would not apply by itself. The push checks this again, since a session can enter such a folder after a compaction already queued entries.

The lint and sync skills are removed: Notion has no broken relative links, frontmatter or git state to check. Consolidate stays as a review that changes only what the owner approves.

**Considered options.** Mirror the wiki to Notion (two copies that drift, and git conflicts stay). Notion's API with a token (a secret on every machine; the connector is already signed in). One `claude -p` for both steps (the run that reads the raw transcript would hold Notion tools). `notion-query-data-sources` for an exact Source lookup (a shared workspace quota that ran out on the first day).
