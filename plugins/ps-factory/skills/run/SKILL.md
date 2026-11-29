---
name: run
description: PingSunn's software factory. Run coding work as an agent team on Orca (Orchestrator → Manager per Story → Lead Dev per Slice, with QA as the Manager's sub-agent and Dev as the Lead Dev's). Use when the owner types /ps-factory:run or asks for "the factory", or when your prompt names you as a ps-factory Orchestrator, Manager, Lead Dev, Dev or QA (`ps-factory role: ...`).
---

# ps-factory

**P**ing**S**unn's software factory.

One Orchestrator per project takes every instruction from the owner and routes it to Stories. Each Story has a Manager, and each Slice of it a Lead Dev, who may spawn Dev sub-agents. The Manager checks every Slice, and finally the whole Story, with QA sub-agents it spawns itself, and runs the Fix Loop between QA and the Lead Dev. The Manager reports to the Orchestrator. Terms are defined in [CONTEXT.md](../../CONTEXT.md); use them exactly.

## 1. Find your role

- The owner invoked `/ps-factory:run` in a project checkout: you are the **Orchestrator**. If the project has no Project Policy yet, the owner sets it up with `/ps-factory:init`.
- Your prompt says `ps-factory role: Manager`, `Lead Dev`, `Dev` or `QA`: you are that role. QA and Dev are sub-agents: the Manager spawns QA, the Lead Dev spawns Dev, and the brief names the role.

Read your role file now and follow it: [Orchestrator](../../roles/orchestrator.md), [Manager](../../roles/manager.md), [Lead Dev](../../roles/lead-dev.md), [Dev](../../roles/dev.md), [QA](../../roles/qa.md).

## 2. Read the runtime

The factory runs on Orca: read [reference/runtime-orca.md](../../reference/runtime-orca.md). Role files say *what* to do; the runtime file says *which command* does it.

## Rules every role keeps

- **Branches.** No work lands on the Target Branch except through a Story pull request. Slices merge into the Story Branch through their own pull requests. See [ADR 0002](../../docs/adr/0002-story-branch-with-slice-prs.md).
- **Merging.** Merge only what the Project Policy lets your role merge. With no policy entry, the owner merges.
- **Language.** The owner talks to the Orchestrator in Thai or English, and the Orchestrator answers in the language the owner used. Every other channel is English only: Orchestrator ↔ Manager, Manager ↔ Lead Dev, Manager ↔ QA, Lead Dev ↔ Dev, all Reports, briefs, state files, pull requests and commits. The Orchestrator translates in both directions. Every role but the Orchestrator writes English everywhere, including their own terminal replies, even when a Claude Code `language` setting or a user-level instruction asks for another language; a role brief overrides that setting. See [ADR 0005](../../docs/adr/0005-english-between-agents.md).
- **Reports.** Every message between roles follows [reference/reports.md](../../reference/reports.md), so the receiver can act on it without asking back.
- **Paths.** Project Policy: `<repo>/.pingsunn-kit/ps-factory/policy.md` (committed). Under `~/.pingsunn-kit/ps-factory/<project>/`: Story Ledger `ledger.md`, Decision Log `decisions.md`, `archive.md`, Story Notes `stories/<story>.md`. `<project>` is the folder name of the project's main checkout.
- **Memory.** Orchestrator and Manager write state to disk before acting; their context is a cache. After a `/clear`, compaction or resume, a SessionStart hook (`scripts/rehydrate.sh`) puts the ledger, the Story Notes, or a Lead Dev's Slice line back. See [ADR 0004](../../docs/adr/0004-state-on-disk-clear-at-checkpoints.md).
- **Lifetimes.** Lead Devs close when their Slice is merged; QA and Dev sub-agents end with their result. Managers are refreshed (replaced by a fresh Manager reading the Story Notes) every 5 merged Slices and after `story-ready`.
- **Models.** Defaults: Manager and the whole-Story QA run `claude-opus-5-5`; Lead Devs, Devs and Slice QAs run `claude-sonnet-5-5`. A `## Models` section in the Project Policy overrides any of them. The Orchestrator is the owner's own chat, so its model is whatever that chat runs; Sonnet is recommended (`/model sonnet`).
- **Commits and PRs** carry no AI attribution of any kind.
