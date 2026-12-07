# ps-factory Project Policy

For a Workspace of one Repo: both the Workspace and the Repo rules live here. In a multi-Repo Workspace use `workspace.md` at the Workspace root and `repo-policy.md` in each Repo instead.

## Branches

- Target Branch: `<the project's development branch>`

## Merging

- Slice pull requests into the Story Branch are merged by: `owner` <!-- owner | manager -->
- Story pull requests into the Target Branch are merged by: `owner` <!-- owner | orchestrator -->
- A role other than the owner merges only when the pull request's checks pass and the QA passed it.

## Limits

- Open Stories at a time: <!-- leave empty for no limit -->

## Workers

- Agent: `auto`

## Claude Workers

Claude worker model overrides. Delete a line to use the Claude default.

- Manager: `claude-opus-5-5`
- Lead Dev: `claude-sonnet-5-5`
- Dev: `claude-sonnet-5-5`
- Slice QA: `claude-sonnet-5-5`
- Story QA: `claude-opus-5-5`

## Codex Workers

Optional model overrides using the same role names. An omitted role uses the Codex default for Orca workers or inherits its parent model for sub-agents.

## Checks

Commands every Lead Dev runs before a review request, and every QA runs when checking:

- `<lint command>`
- `<test command>`

## Project notes

Anything the roles must know about this project that its `CLAUDE.md` / `AGENTS.md` does not already say.
