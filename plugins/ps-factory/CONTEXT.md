# ps-factory

The owner's project-agnostic way of running coding work through a team of agents: one Orchestrator routes work to per-Story Managers, each Manager runs a Lead Dev per Slice and checks each Slice with a QA it spawns as a sub-agent, and each Lead Dev may use Dev sub-agents inside its Slice.

ADRs before 0009 say Lead for Manager and Dev for Lead Dev.

## Language

### Roles

**Orchestrator**:
The single top-level agent per project that the owner talks to; the owner gives every instruction through it, it routes work to Managers, and it is the only role that reports to the owner.
_Avoid_: coordinator, boss

**Manager**:
The agent that owns one Story end to end: it plans the Slices, runs a Lead Dev per Slice, spawns a QA sub-agent for every Slice round and for the whole-Story check, and reports the Story's outcome to the Orchestrator. A project has one Manager per open Story, with no limit unless the Project Policy sets one.
_Avoid_: lead, story lead, foreman, supervisor

**Lead Dev**:
The agent that builds one Slice in its own workspace and opens its pull request; it may spawn Dev sub-agents for parts of the Slice.
_Avoid_: developer, builder, worker

**Dev**:
A sub-agent a Lead Dev spawns inside its Slice, for reading and searching code or for changing files no other Dev touches. It never opens a pull request or messages anyone but its Lead Dev.
_Avoid_: helper, assistant

**QA**:
A sub-agent the Manager spawns fresh to check one Slice round, or the whole Story, against its acceptance criteria and give a verdict.
_Avoid_: reviewer, tester, checker

### Work

**Story**:
One unit of work with its own outcome, owned by exactly one Manager; it may come from a tracker issue or from the owner's prompt. It stays open until its Story Branch is merged into the Target Branch and the owner confirms it is closed.
_Avoid_: เรื่อง, task, ticket, job

**Fix Loop**:
The rounds in which QA fails a Lead Dev's change and the Lead Dev revises it, with the Manager carrying each verdict and spawning a fresh QA per round. Only `blocker` and `should-fix` findings fail a round. After three failed rounds of the same Slice, or when the Lead Dev disputes a finding, the Manager decides and tells the owner; after three failed whole-Story rounds, the owner decides.
_Avoid_: review cycle, iteration

**Story Ledger**:
The Orchestrator's own record of every open Story, one line each, kept outside the project so it survives context loss and is the same from every worktree.
_Avoid_: tracker, board, state file

**Decision Log**:
The Orchestrator's append-only record of every owner decision and Routing choice, with its reason.
_Avoid_: history, journal

**Checkpoint**:
A moment when the Orchestrator has nothing in flight and every state file is current, so its context can be cleared without loss.
_Avoid_: save point, sync point

**Refresh**:
Replacing a Manager with a fresh one that resumes its Story from the Story Notes.
_Avoid_: restart, reset, respawn

**Story Notes**:
A Manager's detailed record of its own Story: its Slices with their acceptance criteria, pull requests, Fix Loop outcomes and decisions.
_Avoid_: story log, journal

**Project Policy**:
The per-project rules the factory follows, such as which branch Stories merge into and whether the Orchestrator may merge without the owner; with no Project Policy, nothing merges until the owner says so.
_Avoid_: config, settings

**Target Branch**:
The branch a Story finally merges into, named by the Project Policy: the branch the project develops on, such as main, dev or develop.
_Avoid_: base branch, trunk, main

**Story Branch**:
The branch a Story's work collects on before one pull request takes it into the Target Branch.
_Avoid_: feature branch, integration branch

**Slice**:
One independent part of a Story, built by one Lead Dev and merged into the Story Branch through its own pull request after QA passes it.
_Avoid_: sub-task, sub-PR, chunk

**Routing**:
The Orchestrator's decision to attach incoming work to an existing Manager's Story or to open a new Story with a new Manager.
_Avoid_: assignment, dispatch

**Report**:
A message carrying a role's result up one level: Lead Dev or QA to Manager, Manager to Orchestrator.
_Avoid_: update, status
