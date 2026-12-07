# Reports

Every Report starts with one subject line, `<type>: <story>[/<slice>]`, then the fields below. Write it so the receiver can act without asking back: links, commands run with their results, and evidence instead of claims.

## Lead Dev ↔ Manager and QA → Manager

- **`review-request`** (Lead Dev → Manager): Slice pull request URL, workspace path, checks run with results, each acceptance criterion with how it is met. In later rounds: each previous finding number with what changed, or why the Lead Dev disputes it.
- **`verdict`** (QA → Manager, as the sub-agent's result; the Manager forwards a `fail` to the Lead Dev): `pass` or `fail`, round number, numbered findings (severity `blocker` / `should-fix` / `nit`, the criterion broken, evidence: command output, file:line, reproduction). Only `blocker` and `should-fix` make it a `fail`; a `pass` may list `nit`s. The whole-Story QA returns its `verdict` the same way.
- **`slice-done`** (Lead Dev → Manager): Slice pull request URL, final round count, checks with results.
- A Lead Dev's question: what is unclear, the options, the Lead Dev's recommendation.

## Manager → Orchestrator

The Manager reports only at these points, nothing else:

- **`needs-decision`**: the question in plain words, the options, the Manager's recommendation, what is paused meanwhile.
- **`awaiting-merge`**: the pull request URL (Slice or Story) and its Repo, the QA verdict, check status.
- **`loop-capped`**: the Slice, the rounds run, the open findings, the Manager's decision and why. For the owner's information; no answer needed.
- **`story-ready`**: the Story pull request URLs in the Workspace's Repo order (the order they merge in), Slices with their Repo and pull requests, the whole-Story QA verdict, anything the owner should check by hand.
- **`blocked`**: what blocks, what was tried, what would unblock it.
- **`refresh-ready`**: the Story Notes are current and the Manager has stopped; Slices still running, by name.

## Orchestrator → Manager

- **`dispatch`**: new or follow-up work routed to the Story, with its acceptance criteria; or a note that a Repo's Target Branch moved, naming the Repo.
- An answer to a Manager's question, sent as a reply to it.
