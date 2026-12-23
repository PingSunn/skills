# Runtime: Orca

Load Orca's own guide once per session (`orca skills get orchestration`) and keep its rules: never poll or watch inboxes (Orca wakes you), never type into another agent's terminal, write message bodies to a file and pass `--body-file` / `--spec-file`, and never retry a failed `send` or `worker-start` on your own. Put `--environment local` on every `worker-start` and `worker-list`.

## Starting and replacing roles

| Action | Command |
| --- | --- |
| *create Story workspace* (Orchestrator) | `orca worktree create --environment local --repo path:<first Repo main checkout> --name <story> --branch ps-factory/<story> --base-branch origin/<Target Branch> --parent-worktree path:<first Repo main checkout> --setup skip --json`; its path is the `path` in the result |
| *start Manager* (Orchestrator) | `orca orchestration worker-start --environment local --worktree path:<Story workspace> --agent <agent> <Manager model flag> --keep-open --task-title "<story>" --spec-file <brief>` |
| *resume Manager* (Orchestrator, for a refresh) | the same command with `--task-title "<story> (resumed)"` and the resume brief |
| *create Run* (Manager, before its first worker) | `orca orchestration run-create --objective "<story>"`; the Run id is in the result |
| *start Lead Dev* (Manager) | `orca orchestration worker-start --environment local --worktree new-child --repo path:<repo main checkout> --name <story>--<slice> --base-branch origin/feat/<story> --agent <agent> <Lead Dev model flag> --task-title "<story>/<slice>" --spec-file <brief>` (a one-Slice Story uses `--base-branch origin/<Target Branch>`). Run it from your Story workspace: `new-child` makes the Lead Dev's workspace a child of it. For a Slice in a Repo other than your Story workspace's, create the workspace first with `orca worktree create --environment local --repo path:<repo main checkout> --name <story>--<slice> --base-branch origin/feat/<story> --parent-worktree path:<Story workspace> --json`, then start the Lead Dev with `--worktree path:<that workspace> --keep-open` in place of `--worktree new-child --repo ... --name ... --base-branch ...` |
| *list workers* | `orca orchestration worker-list --environment local --json` |
| *release worker* | `orca orchestration worker-release --dispatch <id>` |
| *resume Run* (Manager after a reset) | `orca orchestration run-use --id <run_id>` with the Run id from the Story Notes; read your mail first (`orca orchestration check`) |
| *remove Story workspace* (Orchestrator, on close) | for each Lead Dev workspace left under it, then the Story workspace: `orca worktree rm --environment local --worktree path:<workspace> --delete-branch` (check first that it has no uncommitted or unpushed work) |

Each Manager runs in its own Story workspace, a child worktree of the Story's first Repo ([ADR 0015](../docs/adr/0015-story-workspace-per-manager.md)). Lead Dev workspaces are children of the Story workspace, created in the Slice's Repo (Orca accepts a parent from another Repo), so Orca's sidebar shows Workspace → Story → Slice. The Manager never commits in its Story workspace and never pushes its `ps-factory/<story>` branch. Every Repo of the Workspace, and the root itself when it is a folder, must be in `orca repo list`.

### Story Branches and throwaway worktrees (Manager)

Run these with `git -C <repo main checkout>`. `<tmp>` is `~/.pingsunn-kit/ps-factory/<workspace>/tmp/<story>/<repo>`, with `<repo>` as its Workspace path.

| Action | Commands |
| --- | --- |
| *create Story Branch* | `fetch origin <Target Branch>`, then `push origin origin/<Target Branch>:refs/heads/feat/<story>` |
| *sync Story Branch* | `fetch origin <Target Branch> feat/<story>`, `worktree add --detach <tmp> origin/feat/<story>`, then in `<tmp>`: `merge --no-edit origin/<Target Branch>`; on success `push origin HEAD:feat/<story>`; on conflict `merge --abort`. Always finish with `worktree remove --force <tmp>` |
| *Story QA worktrees* | per Repo: `fetch origin feat/<story>`, `worktree add --detach <tmp> origin/feat/<story>`, plus the Repo's setup when its checks need it (the Repo's `orca.yaml` setup script, run in `<tmp>`). Remove each with `worktree remove --force <tmp>` after the verdict, then `worktree prune` |

### Choosing the Story worker agent

- **New Story:** read `Agent` under `## Workers` in Project Policy. With `auto`, resolve from the Orchestrator’s current host: Claude Code → `claude`, Codex → `codex`. If the host is unknown, ask the owner. A fixed `claude` or `codex` selects that agent, and a missing value defaults to `claude` for older policies. Ask the owner to correct any other value before dispatch. Record the resolved `Worker agent: <claude|codex>` in Story Notes before starting the Manager.
- **Existing Story:** use the recorded worker agent for replacement Managers and Lead Devs, even when the owner opens the Orchestrator in another client or changes the project default. If the note is absent on an older Story, verify its last Manager’s agent from the Orca worker receipt, then record it. Ask the owner if it cannot be verified. Never pass `auto` to Orca.
- **Owner-requested switch:** change the worker agent for the named Story at a checkpoint. Preserve the notes, branch, PRs, pending approvals and holds. Check that the old Manager and any workers affected by the switch are idle or stopped, and settle any in-flight work before transferring control. Replace the Manager in the same workspace using its recorded selector, confirm the replacement and update the Manager address and worker agent. Carry the requested agent in the replacement brief so it can recover before the notes are updated. Keep the old routing if a start fails and follow the receipt. After a successful switch, release the superseded idle Manager and record the change in the decision log. Ask the owner before resuming any paused work.

### Models and briefs

Read the worker section for the Story’s resolved agent. If that section is absent, use its legacy heading. When the new heading is present, use it for that agent, including when it has no overrides.

- Claude uses `## Claude Workers` (legacy: `## Models`). Defaults are `claude-opus-5-5` for Manager and Story QA and `claude-sonnet-5-5` for Lead Dev, Dev and Slice QA.
- Codex uses `## Codex Workers` (legacy: `## Codex Models`). If the role has an override, pass `--model <override>` when starting an Orca worker. Otherwise omit the flag and let Orca use its configured Codex model. For a Codex sub-agent, inherit the parent model when no override is specified. Apply an override when the host supports it and report an unsupported override to your coordinator.
- Install ps-factory for the chosen agent on the worker machine. For Codex, verify that the worker host exposes its native sub-agent tools before starting QA rounds. If a Manager cannot spawn an independent QA, report the blocker to the Orchestrator and pause the review.

Every brief's first line is `ps-factory role: <Role>`, its second `Invoke the ps-factory:run skill and follow your role file.`, its third `Write English everywhere, including your terminal replies.` Manager and Lead Dev briefs also include the resolved `Worker agent: <claude|codex>` and Story Notes path. A worker's address is `dispatch:<dispatch_id>` from the start receipt; a Lead Dev's workspace selector is the `id:` the receipt names. The Orchestrator's first `worker-start` binds a Run to it, which holds the Managers. A dispatched worker joins its coordinator's Run unless it binds its own, so each Manager runs *create Run* before its first `worker-start`; its own Run then holds its Lead Devs. QA and Dev sub-agents are not started through Orca: the Manager or Lead Dev spawns them with its agent tool, using the role model rules above.

Lifetimes: Managers use `--keep-open` because Orca auto-releases a worker about two minutes after its `worker_done`, and a Manager must survive between tasks. A Lead Dev in a new child workspace stays open until released: the Manager releases it once its Slice is merged.

## Recovering state

The bundled SessionStart hook handles `compact`, `clear` and `resume` in Claude Code and in Codex when the hook is enabled and trusted. Review it with `/hooks` in Codex. If the hook did not provide context, invoke the factory skill again and state which role is resuming. Use the existing files under the state directory in the run skill:

- Orchestrator reads the ledger and decision log, then follows **On start**.
- Manager reads the Story Notes and follows **Resume**.
- Lead Dev finds its branch in the Story Notes and checks its commits and diff against the Story Branch before continuing. If the Slice or its acceptance criteria are missing, ask the Manager for the brief.

## Sending Reports

| From → to | Command |
| --- | --- |
| Orchestrator → Manager, Manager → Lead Dev, Lead Dev → Manager | `orca orchestration send --to dispatch:<id> --type <dispatch\|question\|status> --subject "<report type>: <story/slice>" --body-file <file>` |
| Worker → its coordinator, answer needed (`needs-decision`, `awaiting-merge`, `blocked`, a Lead Dev's question) | `orca orchestration ask --question "<summary>"`, then end your turn; the answer wakes you |
| Worker → its coordinator, no answer needed (Manager `loop-capped`, `refresh-ready`) | `orca orchestration send --type status --subject "..." --body-file <file>` (no `--to`: it goes to your coordinator) |
| Worker finishing its task (Lead Dev `slice-done`, Manager `story-ready`) | the `worker_done` your dispatch preamble describes, with the Report as its body |
| Answering a message | `orca orchestration reply --id <message_id> --body-file <file>` |

A message sent to a finished worker reopens it as a follow-up task, so routing new work to a settled Manager needs nothing special.

## Workspace housekeeping

- *name Orchestrator session*: `orca chat rename --name "[Orchestrator] <topic>"`, where `<topic>` is a few words on what the owner asked for (e.g. `[Orchestrator] Bug RYTR 51 52 53`), so the session list shows the role and the work instead of the first prompt. With no work given yet, use the Workspace name. It renames the chat it runs in; if it fails (the Orchestrator runs in a terminal tab, not a chat), skip it. Leave the workspace's own name alone.
- Status card: `orca worktree set --worktree active --workspace-status <todo|in-progress|in-review|completed> --comment "<one line>" --json`. Lead Devs set it on their own workspace at `review-request` and `slice-done`. A Manager sets it on its Story workspace when the Story is planned (`in-progress`), at `story-ready` (`in-review`) and when told the Story PRs merged (`completed`).
- Link pull requests: `orca reference add <PR URL> --worktree active --json` (Lead Devs, for their Slice pull request).
- Ask the owner's attention on a workspace: `orca worktree set --worktree active --unread --json`.
- Lost track of mail after a reset: `orca orchestration inbox --terminal run:<run_id> --limit 50 --full` (coordinator) or `--terminal dispatch:<id>` (worker).
