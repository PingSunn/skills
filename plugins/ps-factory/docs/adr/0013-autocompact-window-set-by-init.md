# `autoCompactWindow` sets the compaction point, and init sets it

Context: [ADR 0004](0004-state-on-disk-clear-at-checkpoints.md) keeps auto-compaction as the safety net behind the SessionStart hook, but by default Claude Code compacts only near the full window. In a real run each Manager grew past 30% of its 1M context before anything compacted, which is slow and costly long before the net catches it. The plugin cannot set this for its roles: `hooks.json` carries only hooks, and `orca orchestration worker-start` takes no environment or settings flag, so nothing can be passed per role at launch.

Decision: Claude Code's `autoCompactWindow` setting sets the compaction point. `/ps-factory:init` sets it once per machine in `~/.claude/settings.json`, with the owner's OK, through `scripts/set-autocompact-window.sh`: 30% of the Manager model's context window (300000 for 1M), never below the 100000 minimum. It lowers the top-level key and any `modelSettings.<model>.autoCompactWindow` above that value, never raises one, and keeps a backup. A `CLAUDE_CODE_AUTO_COMPACT_WINDOW` environment variable or a project-level setting overrides it, so init reports those instead of changing them. The setting applies to every Claude Code session on the machine, which the owner is told before agreeing.

## Considered options

- **A prose rule in the role files to compact past 300K:** rejected for the same reason ADR 0004 rejects prose triggers; they get skipped.
- **Pass the setting or env var per role at worker launch:** not possible; `worker-start` has no `--env` or `--settings` flag.
- **Set it from the plugin:** not possible; a plugin's `hooks.json` holds only hooks.
- **Only per-model entries under `modelSettings`:** rejected; the top-level key also covers a Policy that picks other models, and a per-model entry left above the value would still override it, so the script lowers both.
