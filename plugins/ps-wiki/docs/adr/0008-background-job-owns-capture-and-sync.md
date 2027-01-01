# 0008 — The background job owns Capture and sync; hooks only queue

Partly superseded by [ADR 0009](0009-notion-is-the-knowledge-base.md): there is no git sync; the job runs Captures and writes to Notion.

**Context.** SessionEnd started the Capture and the push as detached processes (ADR 0004). Orca kills every process that came from a chat session within a second of closing it. Tested on 2026-12-31 with a job started by `nohup` and one started in a new session: both died. A plain `claude -p` and an Orca terminal session left them alive. So Captures at the end of an Orca chat were lost, and the killed process left the `mkdir` lock behind, which made the next `sync.sh push` give up without a message for up to 5 minutes.

**Decision.** The hooks write a request file to `PS_WIKI_STATE/queue` and stop there. The launchd job watches that folder (`QueueDirectories`), so it is not a child of the session and nothing kills it. It syncs, then runs the queued Captures one at a time. A request stays in `work/` until its Capture succeeds and is retried on every run for a day. The same job runs on every Mac. SessionStart no longer pulls in the foreground: the session reads the local copy, which is at most 15 minutes behind while the job runs.

The lock is now `flock` on a file, which the kernel releases when its holder dies, and git runs without the lock's file descriptor so that a lingering git process cannot keep it. A sync that cannot get the lock says so and exits 1. Skills still run `sync.sh` in the foreground, so the agent sees that error.

Without the job (Linux, or not installed yet) the hooks start the work themselves as before.

**Considered options.** Fix only the lock: Captures would still be lost. Start the worker in its own session with `setsid`: killed as well. Let a daily bot read the transcripts and write the notes: notes arrive up to a day late, and Capture would depend on one machine. A file syncer instead of git: loses the history that Captures are undone with.
