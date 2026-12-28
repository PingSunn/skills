---
name: run
description: >-
  PingSunn's software factory. Run coding work as an agent team on Orca (Orchestrator → one Story Lead per Story, with Dev and QA as the Story Lead's sub-agents). Use when the owner types /ps-factory:run or asks for "the factory", in an ordinary session or a bot's chat, or when your prompt names you as a ps-factory Story Lead, Dev or QA (`ps-factory role: ...`).
---

# ps-factory

**P**ing**S**unn's software factory.

The owner gives every instruction to one Orchestrator, which routes it to Stories. Each Story has one Story Lead, which plans, builds and opens the pull request, with Dev sub-agents for parallel parts and a fresh QA for each round. The owner reviews and merges every pull request. Terms are defined in [CONTEXT.md](../../CONTEXT.md); use them exactly.

## 1. Find your role

- The owner invoked the factory skill (`/ps-factory:run` in Claude Code or `$ps-factory:run` in Codex), in an ordinary session or in an Orca bot's chat: you are the **Orchestrator**. If the Workspace has no Project Policy yet, the owner sets it up with `/ps-factory:init`.
- Your prompt says `ps-factory role: Story Lead`, `Dev` or `QA`: you are that role.
- Your prompt says `Manager` or `Lead Dev`: those roles ended with 0.5.0. Stop and tell whoever started you that this Story began on an older ps-factory.

Read your role file now and follow it: [Orchestrator](../../roles/orchestrator.md), [Story Lead](../../roles/story-lead.md), [Dev](../../roles/dev.md), [QA](../../roles/qa.md).

## 2. Read the runtime

The factory runs on Orca. Role files say *what* to do; [reference/runtime-orca.md](../../reference/runtime-orca.md) says *which command* does it. A Dev does not need it.

## Rules every role keeps

- **Merging.** No agent merges a pull request, whatever a Project Policy or a brief says. The owner reviews and merges every one.
- **Branches.** Work reaches a Target Branch only through a Story's pull request from `feat/<story>`. See [ADR 0002](../../docs/adr/0002-story-branch-with-slice-prs.md) and [ADR 0016](../../docs/adr/0016-two-levels-story-lead.md).
- **Workspace.** The factory runs on a Workspace of one or more Repos ([ADR 0014](../../docs/adr/0014-workspace-of-repos.md)). Find it from where you run: a folder with `.pingsunn-kit/ps-factory/workspace.md` is a multi-Repo Workspace whose Repos that file lists; otherwise a git checkout whose main checkout has `.pingsunn-kit/ps-factory/policy.md` is a Repo, and it belongs to the multi-Repo Workspace in its parent folder when that folder's `workspace.md` lists it, or else is a one-Repo Workspace by itself. A bot's chat runs in the bot's own folder: there, take the project the owner names, find its path with `orca repo list --json`, and ask when more than one fits. The Workspace name is its root folder's name.
- **Paths.** Project Policy: in a one-Repo Workspace, `<repo>/.pingsunn-kit/ps-factory/policy.md` (committed); in a multi-Repo Workspace, Workspace rules in `<workspace>/.pingsunn-kit/ps-factory/workspace.md` and each Repo's rules in `<repo>/.pingsunn-kit/ps-factory/policy.md`. Where both name a section, `workspace.md` wins. Story Notes: `~/.pingsunn-kit/ps-factory/<workspace>/stories/<story>.md`.
- **Older policies.** A policy with a `## Merging` section or lines for `Manager`, `Lead Dev`, `Slice QA` or `Story QA` is from before 0.5.0. Ignore those lines, use the defaults for whatever is missing, and (Orchestrator) tell the owner once that `/ps-factory:init` updates it.
- **Language.** The Orchestrator answers the owner in the language the owner used, Thai or English. Everything else is English: messages between roles, briefs, Story Notes, pull requests, commits, and the terminal replies of every role but the Orchestrator, even when a `language` setting or a user-level instruction asks for another language. See [ADR 0005](../../docs/adr/0005-english-between-agents.md).
- **Memory.** Write state to disk before you act on it; your context is a cache.
- **Commits and pull requests** carry no AI attribution of any kind.
