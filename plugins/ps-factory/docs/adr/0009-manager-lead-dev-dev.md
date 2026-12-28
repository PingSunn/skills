# Manager, Lead Dev and Dev; both QAs as Manager sub-agents

Superseded by [ADR 0016](0016-two-levels-story-lead.md): the Story Lead replaces the Manager and the Lead Dev.

Context: the owner wanted more Stories at once, a whole-Story QA that knows every Slice's history, and room for a Slice to use more than one agent without a new pull request each time.

Decision:

- The per-Story role is now the **Manager**, the per-Slice role the **Lead Dev**, and **Dev** is a sub-agent the Lead Dev spawns inside its Slice, for reading and searching code or for files no other Dev touches. Devs never commit, open pull requests or message the Manager. ADRs before this one say Lead for Manager and Dev for Lead Dev.
- No default limit on open Stories; the Project Policy may set one. The Orchestrator says how many Stories are open each time it opens one.
- The whole-Story QA is a fresh sub-agent of the Manager, like the Slice QA, with a brief built from the Story Notes: the Story's criteria, every Slice with its criteria, pull request and verdicts. This supersedes the separate Story QA of [ADR 0006](0006-slice-qa-as-lead-subagent.md).
- More Slices or more Lead Devs than planned need the owner's OK through `needs-decision`, because every agent counts against the owner's usage limits.
- Fix Loop: only `blocker` and `should-fix` fail a round; `nit`s ride along with a `pass`. After three failed rounds of the same Slice the Manager decides and sends a `loop-capped` Report so the owner knows; after three failed whole-Story rounds the owner decides. A failed whole-Story round becomes one fix Slice with all its findings.
- Managers are refreshed every 5 merged Slices (was 3, [ADR 0004](0004-state-on-disk-clear-at-checkpoints.md)) and after `story-ready`. Stories aim for 2 to 4 Slices, so 3 rarely triggered, and compaction plus the hook cover overflow in between.
- Slice branches are `feat/<story>--<slice>`. After a reset the hook gives the Lead Dev its Slice line from the Story Notes; git holds its progress, so the Lead Dev keeps no notes file.

## Considered options

- **Fork the Manager's context for the Story QA:** rejected; a refreshed Manager's context is incomplete, and a fork inherits its beliefs, which defeats an independent check.
- **Several Lead Devs on one Slice:** rejected; they would write to one branch. More parallel work means more Slices.
- **A new role name for a Dev with sub-agents:** rejected; it still owns one Slice and one pull request.
- **A notes file per Lead Dev:** rejected; write-ahead on every step costs time and tokens, and git already records the Slice's progress.

## Consequences

The owner can no longer watch the Story QA in its own pane. The brief strings changed (`ps-factory role: Manager` / `Lead Dev`), so a Story started under 0.1.x cannot resume under 0.2.0.
