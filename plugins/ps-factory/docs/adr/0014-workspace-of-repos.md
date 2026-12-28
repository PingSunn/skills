# A Workspace holds one or more Repos, and a Story may span several

Amended by [ADR 0016](0016-two-levels-story-lead.md): the Story Lead builds in the Story workspace, and merges and QA no longer use throwaway worktrees.

Context: some projects are several git repositories kept side by side in one folder (for example a schema repo, a backend and a UI), and one feature often needs a change in more than one of them. The factory assumed one repository per project: one Project Policy, one Story Branch per Story, Story workspaces as children of the repository's main checkout, and a state folder named after it. The owner wants to give work once, from the parent folder, and have one Manager carry a feature across every repository it touches.

Decision: the factory runs on a **Workspace**: the folder the Orchestrator runs in, holding one or more **Repos**. A single-repository project is a Workspace of one Repo whose root is the Repo itself; there is one model, not two.

- **Policy in two levels.** Workspace-level rules (merging, limits, workers and models, the Repo list in merge order) and Repo-level rules (Target Branch, checks, notes). A one-Repo Workspace keeps both in its `policy.md`, as before. A multi-Repo Workspace keeps the Workspace level in `<workspace>/.pingsunn-kit/ps-factory/workspace.md`, which is not committed anywhere because the parent folder is not a repository, and each Repo keeps its Repo level in its own committed `policy.md`.
- **One Story, many Repos.** A Story touches one or more Repos and has one Manager. It has a Story Branch `feat/<story>` and a Story pull request in every Repo it touches. Each Slice lives in exactly one Repo; a change that needs two Repos becomes two Slices, the second depending on the first. The Story is ready only when every one of its Story pull requests is, and they merge in the Workspace's Repo order (for example the schema before the backend before the UI), so the shared environment never runs half a feature longer than it must.
- **The Manager never edits a checkout.** It runs in its own Story workspace ([ADR 0015](0015-story-workspace-per-manager.md)); no single checkout holds a multi-Repo Story, so it does not work in one: it creates each Story Branch with a push from the Target Branch, and does every merge into a Story Branch, and every whole-Story QA, in throwaway `git worktree`s under the state folder. A conflict it cannot settle in a plain merge becomes a sync Slice for a Lead Dev. Lead Devs still get a child worktree in their Slice's Repo.
- **State is per Workspace**, at `~/.pingsunn-kit/ps-factory/<workspace>/`, named after the Workspace root's folder. The ledger lists a Story's Repos instead of its single Story Branch, and the Story Notes record each Repo's Story Branch and Story pull request. `/ps-factory:init` migrates existing state to this format with the owner's OK.

## Considered options

- **One Story per Repo, linked by the Orchestrator:** rejected; nobody would own the feature as a whole, and the whole-Story QA could not check how the Repos work together.
- **Keep single-Repo projects on the old model:** rejected; two models would mean every rule written twice, the reason Herdr was dropped ([ADR 0011](0011-orca-only.md)).
- **A Manager worktree per Repo:** rejected; it multiplies workspaces in Orca's sidebar by the number of Repos for little gain, since the Manager only merges and reads.
- **Discover Repos from sub-folders instead of listing them:** rejected; the merge order between Repos is a decision the owner makes once, not something to infer.
