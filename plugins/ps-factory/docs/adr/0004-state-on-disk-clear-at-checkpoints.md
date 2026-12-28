# State on disk, clear at checkpoints, refresh Leads

Amended by [ADR 0016](0016-two-levels-story-lead.md): the Story Notes are the only state files, and nothing is refreshed on a schedule.

Refresh interval changed to 5 merged Slices by [ADR 0009](0009-manager-lead-dev-dev.md). The point where the auto-compaction safety net fires is set by `autoCompactWindow`, which `/ps-factory:init` sets up ([ADR 0013](0013-autocompact-window-set-by-init.md)).

The Orchestrator and Leads treat their context as a cache: they write state to disk before acting (Story Ledger, Decision Log, Story Notes), and a SessionStart hook re-injects that state after any `/clear`, compaction or resume. The owner clears the Orchestrator at checkpoints it announces; auto-compaction stays on only as a safety net. Leads cannot be cleared by another agent under Orca's rules, so the Orchestrator refreshes them instead, replacing a Lead with a fresh one that resumes from its Story Notes, every 3 merged Slices and after `story-ready`. Devs and QAs are per Slice and close when it is done, so they never need either.

## Considered options

- **Compaction only:** rejected; summaries drift and stack on each other, and can contradict the ledger.
- **A prose rule to re-read the ledger after compaction:** rejected; prose triggers get skipped, which is why the hook exists.
- **Refresh Leads after every Slice:** rejected; too many Opus restarts and hand-overs while other Slices are running.
- **One QA for the whole Story:** rejected; its context grows with every Slice.
