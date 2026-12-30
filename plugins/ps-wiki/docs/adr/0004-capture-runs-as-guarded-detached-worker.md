# 0004 — Capture is a detached worker; a script writes the Drafts

Partly superseded by [ADR 0008](0008-background-job-owns-capture-and-sync.md): the hooks queue the work and the launchd job does it.

Partly superseded by [ADR 0006](0006-direct-capture-two-hooks-weekly-consolidation.md): the script writes pages instead of Drafts, and PreCompact is replaced by SessionStart after compaction.

**Context.** ADR 0003 puts a Capture on SessionEnd and PreCompact. Those hooks time out after 5 seconds, a Capture takes much longer, and the `claude -p` it starts is itself a Claude Code session whose own hooks would fire (committing the wiki, pulling, or starting another Capture).

**Decision.** `capture.sh` is the hook-side spawner: it checks the cheap skip rules and starts `capture-run.sh` detached with `nohup`, so the hook returns at once. `capture-run.sh` decides on the transcript, reads from a per-session cursor in `PS_WIKI_STATE` and advances it only after a successful run. The extractor is `claude -p` limited to Read, Grep and Glob, run in the wiki directory with `PS_WIKI_CAPTURE_RUN=1`; every ps-wiki hook script exits at once when that variable is set. The extractor returns Drafts as JSON (`--json-schema`), and the script, not the model, writes the files: it validates `kind`, accepts only a relative `wiki/<path>.md` target without `..`, never overwrites an existing file, drops any Draft that looks like it holds a secret, and writes only under `inbox/`. After writing, it runs the normal wiki push. If a transcript is later rewritten shorter than the cursor, the cursor resets and the whole transcript is extracted again; Review drops the resulting duplicate Drafts.

**Considered options.** Let the extractor write the Draft files itself (needs write tools, and "never outside `inbox/`" would rest on the prompt). Detect the Capture's own session by transcript content or cwd instead of an environment variable (fragile; the variable is inherited by every hook the child starts). `claude --bare` for the extractor (skips hooks, but also skips OAuth and keychain auth).
