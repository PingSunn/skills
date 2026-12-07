# ps-factory Workspace Policy

For a Workspace of several Repos. Each Repo keeps its own Target Branch, checks and notes in `<repo>/.pingsunn-kit/ps-factory/policy.md`; the rules below apply to every Repo and override the same sections in a Repo's policy.

## Repos

Story pull requests merge in this order, top first. Paths are relative to this folder.

1. `<repo>`

## Merging

- Slice pull requests into a Story Branch are merged by: `owner` <!-- owner | manager -->
- Story pull requests into a Target Branch are merged by: `owner` <!-- owner | orchestrator -->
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

## Workspace notes

Anything every role must know about how the Repos fit together (contracts between them, which Repo owns shared data, shared tooling).
