# ps-factory Workspace Policy

For a Workspace of several Repos. Each Repo keeps its own Target Branch, checks and notes in `<repo>/.pingsunn-kit/ps-factory/policy.md`; the rules below apply to every Repo and override the same sections in a Repo's policy.

## Repos

Story pull requests merge in this order, top first. Paths are relative to this folder.

1. `<repo>`

## Limits

- Open Stories at a time: <!-- leave empty for no limit -->
- Heavy builders at a time per host: `2` <!-- agents that write code and run checks at once, on the machine the factory runs on -->

## Workers

- Agent: `auto`

## Claude Workers

Claude model per role, as an alias (`opus`, `sonnet`), never a pinned version, so each role runs on the latest release. Delete a line to use the default shown here. Nothing above `opus`.

- Story Lead: `opus`
- Story Lead, Story under about 300 lines: `sonnet`
- Dev: `sonnet`
- QA: `sonnet`
- Final QA: `sonnet` <!-- must differ from the Story Lead's model: opus after a sonnet Lead -->

## Codex Workers

Optional model overrides using the same role names. An omitted role uses the Codex default for Orca workers or inherits its parent model for sub-agents. `Final QA` needs a model other than the Story Lead's.

## Workspace notes

Anything every role must know about how the Repos fit together (contracts between them, which Repo owns shared data, shared tooling).
