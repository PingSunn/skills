# Each Manager runs in its own Story workspace and coordinates its own Run

Superseded by [ADR 0016](0016-two-levels-story-lead.md): the Story workspace is top-level, on the Story Branch, and the Story Lead builds in it.

Context: since [ADR 0014](0014-workspace-of-repos.md) every Manager ran at the Workspace root, the same checkout as the Orchestrator. In Orca's sidebar the Managers showed up as extra agents beside the Orchestrator, and every Lead Dev sat directly under the root, so the owner could not see which Slices belonged to which Story. Orca nests workspaces, not agents, so the only way to show the Orchestrator → Manager → Lead Dev tree is to give each Manager a workspace of its own. Separately, a Manager started by the Orchestrator never created a Run of its own: its first `worker-start` joined the Orchestrator's Run, and the runtime reference's `run-use <run_id>` was missing its `--id` flag, so a refreshed Manager could not take over a Run.

![Orca sidebar before and after: Managers at the Workspace root with a flat list of Lead Devs, then one Story workspace per Manager with its Lead Devs nested under it](assets/0015-story-workspace.png)

Decision:

- **Story workspace.** When it opens a Story, the Orchestrator creates a **Story workspace**: an Orca child worktree named `<story>` in the Story's first Repo (in the Workspace's Repo order), under that Repo's main checkout, on a local branch `ps-factory/<story>` cut from the Target Branch. The branch is never pushed. The Manager runs there, and its Lead Devs' workspaces are children of it, also when a Slice lives in another Repo (Orca accepts a parent from another repository). The Manager still never edits a checkout: its merges and whole-Story QA stay in throwaway worktrees under the state folder. It may set its own workspace's status card.
- **Own Run.** A Manager runs `orca orchestration run-create --objective <story>` before its first `worker-start`, so its Lead Devs join its own Run, and records the Run id in its Story Notes. A replacement Manager takes it over with `run-use --id <run_id>`.
- **Lifetime.** The Story workspace lives as long as the Story. A refreshed Manager starts in the same Story workspace. On close, after releasing the Manager, the Orchestrator removes it with its branch.

## Considered options

- **A folder workspace per Story:** rejected. A folder must be added as its own Orca project, so it sits at the top of the sidebar rather than under the Workspace, and Orca's CLI can only hide a folder project, not remove it, so every closed Story would leave one behind.
- **Keep Managers at the Workspace root:** rejected; the owner asked for the tree to show in Orca.
- **A Manager worktree in every Repo the Story touches:** rejected for the reason in ADR 0014: it multiplies workspaces by the number of Repos for nothing, since one workspace can parent Lead Devs from any Repo.
