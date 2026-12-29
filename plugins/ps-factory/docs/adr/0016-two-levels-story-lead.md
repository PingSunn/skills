# Two levels: one Story Lead builds the Story, and the owner merges

Supersedes [ADR 0009](0009-manager-lead-dev-dev.md) and [ADR 0015](0015-story-workspace-per-manager.md), and amends 0002, 0004, 0006, 0007, 0008, 0010 and 0014 as noted in each.

Context: a review traced real Stories from Orca's Task and mail timestamps. One traced Story took 512 minutes from its first builder to its last merge, and builders worked for 66 of them. The rest was waiting: each Slice waited for the owner to merge the one before it, CI started only after QA had passed because pull requests stayed drafts until then, and questions crossed two levels. Some of those questions were never answered, and the Manager decided for the owner. Starting a workspace and an agent was cheap; the hand-overs were not.

Decision:

- **Two levels.** Orchestrator → Story Lead. The Story Lead replaces Manager and Lead Dev: it plans, builds, integrates and opens the pull request, with Dev sub-agents for parallel parts. A worker's `ask` reaches the agent the owner talks to in one hop, and no role decides for the owner because an answer did not come.
- **One Story, one top-level workspace** on the real branch `feat/<story>`. There is no placeholder branch. Child workspaces exist only for a Story that spans Repos or has parts built at the same time.
- **One branch and one pull request** for a Story in one Repo under about 1,500 changed lines. A Slice exists only per Repo or for parts that really run in parallel.
- **The owner reviews and merges every pull request,** Slices included. No Project Policy setting changes that. So that a merge does not hold up the work, a Slice that depends on another starts from that Slice's branch once it has passed QA and CI. If the owner wants a change on the earlier Slice, it is fixed there and the later one is rebased.
- **CI runs beside QA.** The pull request opens ready for review when the Story Lead asks for review. `CI starts: after QA` in a Repo's policy keeps the old order where a Repo needs it.
- **QA is a fresh sub-agent with a fixed brief** (criteria, pull request, workspace, open findings), so the builder cannot steer it. A Story with Slices, or one that touches money, gets its final check from an Orca worker the Orchestrator starts on another model. Later rounds check only the diff since the last reviewed commit; `nit`, comment and documentation changes start no round.
- **A disputed finding goes to the owner.** The Manager used to settle it; the Story Lead wrote the code and cannot.
- **One notification per pull request,** when QA and CI have both passed.
- **Orca holds the state it already keeps.** Tasks with `--deps` are the queue, `ask` / `reply` / `worker_done` replace the Report types, and a message to a finished worker reopens it with its context, which replaces the refresh. The Story Ledger, Decision Log and archive are gone. The Story Notes stay, because they are what a reset agent resumes from.
- **A bot is optional.** In a bot's chat the Orchestrator uses Items and `watch-pr`. An ordinary session has neither, so it looks at open pull requests when the owner writes.
- **Models:** Story Lead `opus`, or `sonnet` for a Story under about 300 lines; Dev and QA `sonnet`; nothing above `opus`. Two heavy builders per host by default.

## Considered options

- **Let an agent merge Slices into the Story Branch:** rejected by the owner, who reviews every pull request. Stacking removes most of the wait instead.
- **Keep the Manager for large Stories:** rejected; two models would mean every rule written twice.
- **`worker-start --worktree new-top-level`** to create workspace and worker in one step: not usable, because it cannot name the branch and adds the user's branch prefix. `worktree create --branch --no-parent` followed by `worker-start --worktree path:` gives the real branch.
- **Report a stacked Slice as soon as it passes:** rejected; until it is rebased its pull request targets the other Slice's branch, and merging it there would leave it out of the Story.
- **Let the Final QA check the pull request in addition to the Story Lead's own QA:** rejected; one independent check per pull request is enough, and a second costs a round.

## Consequences

A Story started before 0.5.0 cannot continue under 0.5.0. A CI run can be spent on a commit QA then fails; cancelling superseded runs limits that. A pull request shows as ready on the host while QA is still checking it, so the owner goes by the Orchestrator's notification. A later Slice gets its ready notification only after the earlier one is merged and it has been rebased.
