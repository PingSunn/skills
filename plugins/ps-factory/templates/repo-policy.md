# ps-factory Repo Policy

The Repo-level rules for a Repo in a multi-Repo Workspace. Limits and workers come from the Workspace's `workspace.md`.

## Branches

- Target Branch: `<the Repo's development branch>`

## Checks

Commands the Story Lead runs before asking for review, and every QA runs when checking:

- `<lint command>`
- `<test command>`

## CI

- CI starts: `with QA` <!-- with QA | after QA: only where this Repo's CI cannot run beside QA -->

## Project notes

Anything the roles must know about this Repo that its `CLAUDE.md` / `AGENTS.md` does not already say.
