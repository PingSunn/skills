# 0001 — The plugin owns git sync, not the editor

Superseded by [ADR 0009](0009-notion-is-the-knowledge-base.md).

Partly superseded by [ADR 0008](0008-background-job-owns-capture-and-sync.md): the hooks queue the work and the launchd job does it.

Partly superseded by [ADR 0006](0006-direct-capture-two-hooks-weekly-consolidation.md): no commit on Stop; `log.md` is frozen.

**Context.** The wiki was an Obsidian vault synced by the obsidian-git plugin. Sync ran only while Obsidian was open, so commits made by Claude sessions sat unpushed (11 commits once), and the wiki is used from several machines.

**Decision.** The ps-wiki plugin syncs the repo itself: `pull --rebase` on SessionStart (startup), `commit` on every Stop, `push` in the background on SessionEnd, and a launchd job runs `sync.sh push` every 15 minutes to catch edits made outside Claude. A `mkdir` lock serialises runs. A rebase conflict aborts the rebase, records `~/.pingsunn-kit/ps-wiki/sync-error`, and the next SessionStart reports it; nothing is auto-resolved or force-pushed. `log.md` uses `merge=union` so appends from two machines both survive.

**Amended (0.5.2).** A LaunchAgent needs a desktop login, so on a headless Mac `install-launchd.sh` writes the same job as a LaunchDaemon with `UserName` and the user name in its label (several users can share the Mac), and prints the `sudo` command that loads it. A crontab was not used, to keep one scheduler and one `setup.sh check`.

**Considered options.** Hooks only (hand edits wait for the next Claude session); launchd only (up to 15 minutes late, no pull before a session reads the wiki); commit and push on every Stop (a network round-trip on every turn).
