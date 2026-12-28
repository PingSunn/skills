# ps-factory

The owner's project-agnostic way of running coding work through a team of agents: one Orchestrator routes work to Stories, and one Story Lead per Story plans it, builds it, has it checked and opens its pull request. The owner merges.

ADRs before 0016 describe three levels: their Manager and Lead Dev are now one Story Lead. ADRs before 0009 say Lead for Manager and Dev for Lead Dev. ADRs before 0014 say project for Workspace and assume a single Repo.

## Language

### Roles

**Orchestrator**:
The agent the owner talks to, in an ordinary session or in an Orca bot's chat: it routes work to Stories, starts one Story Lead per Story, carries questions and answers, and tells the owner when a pull request is ready. It never builds and never merges.
_Avoid_: coordinator, boss

**Story Lead**:
The agent that owns one Story end to end: it plans, builds, integrates, has the work checked and opens the pull request.
_Avoid_: manager, lead dev, foreman, supervisor

**Dev**:
A sub-agent a Story Lead spawns for a part of its Story, to read and search code or to change files no other agent touches. It never commits, opens a pull request or messages anyone but its Story Lead.
_Avoid_: helper, assistant

**QA**:
A fresh agent that checks one pull request for one round against its acceptance criteria and gives a verdict. It is a sub-agent of the Story Lead and gets a fixed brief, so that the builder cannot steer it.
_Avoid_: reviewer, tester, checker

**Final QA**:
The QA of a whole Story that has Slices or touches money: a separate Orca worker the Orchestrator starts, on a model other than the Story Lead's.
_Avoid_: Story QA, whole-Story check

### Place

**Workspace**:
The folder the factory works on, holding one or more Repos. A bot's chat works on the Workspace the owner names. A single-repository project is a Workspace of one Repo whose root is the Repo itself.
_Avoid_: project, monorepo, root

**Story workspace**:
The top-level Orca worktree a Story Lead builds in, one per Story, on the Story Branch of the Story's first Repo. It has child workspaces only for a Story that spans Repos or has parts built at the same time.
_Avoid_: Manager worktree, Story folder

**Repo**:
One git repository in a Workspace, with its own Target Branch, checks and pull requests.
_Avoid_: project, service, module

### Work

**Story**:
One unit of work with its own outcome, owned by exactly one Story Lead; it may come from a tracker issue or from the owner's prompt. It touches one or more Repos, and stays open until the owner has merged every one of its pull requests and confirms it is closed.
_Avoid_: เรื่อง, task, ticket, job

**Fix Loop**:
The rounds in which QA or CI fails a pull request and the Story Lead revises it. Only `blocker` and `should-fix` findings fail a round, and each later round checks only what changed since the last reviewed commit. After three failed rounds, or when the Story Lead disputes a finding, the question goes to the owner through the Orchestrator.
_Avoid_: review cycle, iteration

**Story Notes**:
The record of one Story on disk: its status, workers, workspaces, pull requests, acceptance criteria, review rounds and decisions. The Orchestrator creates it, the Story Lead keeps it, and either can resume from it.
_Avoid_: story log, journal, ledger

**Project Policy**:
The rules the factory follows, in two levels: Workspace rules (limits, workers and models, the Repos in merge order) and each Repo's rules (its Target Branch, checks, CI and notes). A one-Repo Workspace keeps both in the Repo's `policy.md`; a multi-Repo Workspace keeps the Workspace rules in `workspace.md` at its root.
_Avoid_: config, settings

**Target Branch**:
The branch a Story finally merges into in one Repo, named by that Repo's Project Policy: the branch the Repo develops on, such as main, dev or develop.
_Avoid_: base branch, trunk, main

**Story Branch**:
The branch `feat/<story>` a Story's work collects on in one Repo before one Story pull request takes it into that Repo's Target Branch. A Story has one Story Branch per Repo it touches.
_Avoid_: feature branch, integration branch

**Slice**:
A part of a Story with its own pull request, in exactly one Repo. It exists only because the Story spans Repos or because parts of it are really built at the same time; any other Story is one branch and one pull request.
_Avoid_: sub-task, sub-PR, chunk

**Stacked Slice**:
A Slice started from the branch of an earlier Slice that has passed QA and CI but is not merged yet.
_Avoid_: dependent Slice

**Heavy builder**:
An agent that writes code and runs a Repo's checks at the moment. The Project Policy caps how many a host runs at once.
_Avoid_: job, thread

**Routing**:
The Orchestrator's decision to send incoming work to an open Story or to open a new one.
_Avoid_: assignment, dispatch
