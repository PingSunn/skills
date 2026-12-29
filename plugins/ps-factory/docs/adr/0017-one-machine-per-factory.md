# The factory runs whole on one machine, and any machine can be it

Context: the factory should also run on a headless Orca server, with the owner's laptop paired to it only as the screen. The question was what ties the plugin to the laptop, and whether the Story Notes in `~/.pingsunn-kit/ps-factory/` must move to a place both machines can read.

Decision:

- **One machine holds everything:** the Orchestrator, its workers, the workspaces and the Story Notes. The owner opens the Orchestrator's chat on that machine. Starting workers on another machine with `--on` is not supported.
- **Story Notes stay in the home folder of that machine.** Their readers and the SessionStart hook all run there, and the notes name workspace paths, Runs and Dispatches that mean nothing elsewhere. A project moves between machines only when it has no open Story.
- **`--environment local` stays.** It looked like a laptop setting, but it means the Orca of the machine the command runs on, and it wins over `ORCA_ENVIRONMENT` or a pairing code in the shell. Without it, a shell that selects another server sends the command there.
- **The Project Policy gets no new line.** The builder cap per host from [ADR 0016](0016-two-levels-story-lead.md) is the only thing a Workspace has to say about its machine.

## Considered options

- **Keep the Orchestrator on the laptop and send workers with `--on`:** rejected by the owner. State, workspaces and questions would be split over two machines, and the work would depend on the laptop being awake.
- **Keep the Story Notes in the repo or a synced folder:** rejected. Nothing reads them from a second machine, and each update would become a commit or a sync conflict.
- **A builder cap per named machine:** rejected until one project really runs on two machines at once; it would put host names in committed files.

## Consequences

The role files are the same on every machine. What must be installed on a new one is in the README, under "Run the factory on another machine".
