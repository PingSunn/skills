---
name: run
description: >-
  PingSunn's software factory. Run coding work as an agent team on Orca (Orchestrator → Manager per Story → Lead Dev per Slice, with QA as the Manager's sub-agent and Dev as the Lead Dev's). Use when the owner types /ps-factory:run or asks for "the factory", or when your prompt names you as a ps-factory Orchestrator, Manager, Lead Dev, Dev or QA (`ps-factory role: ...`).
---

# ps-factory

**P**ing**S**unn's software factory.

One Orchestrator per project takes every instruction from the owner and routes it to Stories. Each Story has a Manager, and each Slice of it a Lead Dev, who may spawn Dev sub-agents. The Manager checks every Slice, and finally the whole Story, with QA sub-agents it spawns itself, and runs the Fix Loop between QA and the Lead Dev. The Manager reports to the Orchestrator. Terms are defined in [CONTEXT.md](../../CONTEXT.md); use them exactly.

## 1. Find your role

- The owner invoked the factory skill (`/ps-factory:run` in Claude Code or `$ps-factory:run` in Codex) at a Workspace root: you are the **Orchestrator**. If the Workspace has no Project Policy yet, the owner sets it up with `/ps-factory:init`.
- Your prompt says `ps-factory role: Manager`, `Lead Dev`, `Dev` or `QA`: you are that role. QA and Dev are sub-agents: the Manager spawns QA, the Lead Dev spawns Dev, and the brief names the role.

Read your role file now and follow it: [Orchestrator](../../roles/orchestrator.md), [Manager](../../roles/manager.md), [Lead Dev](../../roles/lead-dev.md), [Dev](../../roles/dev.md), [QA](../../roles/qa.md).

## 2. Read the runtime

The factory runs on Orca: read [reference/runtime-orca.md](../../reference/runtime-orca.md). Role files say *what* to do; the runtime file says *which command* does it.

## Rules every role keeps

- **Workspace.** The factory runs on a Workspace of one or more Repos ([ADR 0014](../../docs/adr/0014-workspace-of-repos.md)). Find it from where you run: a folder with `.pingsunn-kit/ps-factory/workspace.md` is a multi-Repo Workspace whose Repos that file lists; otherwise a git checkout whose main checkout has `.pingsunn-kit/ps-factory/policy.md` is a Repo, and it belongs to the multi-Repo Workspace in its parent folder when that folder's `workspace.md` lists it, or else is a one-Repo Workspace by itself. The Workspace name is its root folder's name.
- **Branches.** No work lands on a Target Branch except through a Story pull request. A Story has a Story Branch `feat/<story>` in each Repo it touches; each Slice lives in one Repo and merges into that Repo's Story Branch through its own pull request. See [ADR 0002](../../docs/adr/0002-story-branch-with-slice-prs.md).
- **Merging.** Merge only what the Project Policy lets your role merge. With no policy entry, the owner merges.
- **Language.** The owner talks to the Orchestrator in Thai or English, and the Orchestrator answers in the language the owner used. Every other channel is English only: Orchestrator ↔ Manager, Manager ↔ Lead Dev, Manager ↔ QA, Lead Dev ↔ Dev, all Reports, briefs, state files, pull requests and commits. The Orchestrator translates in both directions. Every role but the Orchestrator writes English everywhere, including their own terminal replies, even when a Claude Code `language` setting or a user-level instruction asks for another language; a role brief overrides that setting. See [ADR 0005](../../docs/adr/0005-english-between-agents.md).
- **Reports.** Every message between roles follows [reference/reports.md](../../reference/reports.md), so the receiver can act on it without asking back.
- **Paths.** Project Policy: in a one-Repo Workspace, `<repo>/.pingsunn-kit/ps-factory/policy.md` (committed); in a multi-Repo Workspace, Workspace rules in `<workspace>/.pingsunn-kit/ps-factory/workspace.md` and each Repo's rules in `<repo>/.pingsunn-kit/ps-factory/policy.md`. Where both name a section, `workspace.md` wins. Under `~/.pingsunn-kit/ps-factory/<workspace>/`: Story Ledger `ledger.md`, Decision Log `decisions.md`, `archive.md`, Story Notes `stories/<story>.md`, and `tmp/` for the Manager's throwaway worktrees.
- **Memory.** Orchestrator and Manager write state to disk before acting; their context is a cache. After a reset, use SessionStart context or follow the runtime reference to recover from disk. See [ADR 0004](../../docs/adr/0004-state-on-disk-clear-at-checkpoints.md).
- **Lifetimes.** Lead Devs close when their Slice is merged; QA and Dev sub-agents end with their result. Managers are refreshed (replaced by a fresh Manager reading the Story Notes) every 5 merged Slices and after `story-ready`.
- **Models.** Use the worker agent and role model rules in the runtime reference. The Orchestrator uses the model of the owner's chat.
- **Commits and PRs** carry no AI attribution of any kind.
