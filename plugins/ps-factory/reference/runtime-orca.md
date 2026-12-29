# Runtime: Orca

Load Orca's own guide once per session (`orca skills get orchestration`) and keep its rules: never poll (Orca wakes you), never type into another agent's terminal, write long text to a file and pass `--body-file` / `--spec-file`, and never retry a failed `send` or `worker-start` on your own.

**`<here>`** in the commands below stands for `--environment local`: the Orca of the machine you run on, whichever machine that is, even when `ORCA_ENVIRONMENT` or a pairing code in your shell selects another. It is defined only in this line. The Orchestrator, its workers, the workspaces and the Story Notes all live on that one machine; starting workers on another one with `--on` is not supported ([ADR 0017](../docs/adr/0017-one-machine-per-factory.md)).

## Orchestrator

| Action | Command |
| --- | --- |
| *am I a bot* | `orca bot item list --here`: it lists Items in a bot's chat, and fails with `Name the bot with --bot, or run this from the bot's chat` in an ordinary session |
| *name the session* | `orca chat rename --name "[Orchestrator] <topic>"`, a few words on what the owner asked for, or the Workspace name. If it fails, skip it |
| *Run* | One Run holds every Story of this chat. `orca orchestration run-current` shows it; without one, `orca orchestration run-create <here> --objective "ps-factory: <workspace>"`. After a reset or in a new chat, take over the Run the Story Notes name: `orca orchestration run-use --id <run_id>`. In a bot's chat, do that only when a `send` to its workers is refused: `run-use` lets go of every other Run the chat holds |
| *queue a Story* | `orca orchestration task-create <here> --task-title "<story>" --spec-file <brief>`, plus `--deps '["<task_id>"]'` when it needs another Story first. `orca orchestration task-list <here> --ready --brief` lists what can start |
| *create the Story workspace* | `orca worktree create <here> --repo path:<main checkout> --name <story> --branch feat/<story> --base-branch origin/<Target Branch> --no-parent --setup run --json`. Run `git fetch origin <Target Branch>` in the main checkout first |
| *start the Story Lead* | `orca orchestration worker-start <here> --task <task_id> --worktree path:<Story workspace> --agent <agent> --model <Story Lead model> --keep-open`, plus `--item <n>` in a bot's chat |
| *message a Story Lead* | `orca orchestration send --to dispatch:<dispatch_id> --subject "<story>: <what>" --body-file <file>` |
| *hold a question* | `orca orchestration send --to dispatch:<dispatch_id> --thread-id <message_id> --subject "Asking the owner" --body "<what you asked>"`; later answer it with `orca orchestration reply --id <message_id> --body-file <file>` |
| *start the Final QA* | `orca orchestration worker-start <here> --worktree path:<Story workspace> --agent <agent> --model <Final QA model> --task-title "<story>: final QA <round>" --spec-file <brief>`, plus `--item <n>` in a bot's chat |
| *what happened while away* | `orca orchestration inbox --run <run_id> --pending-questions`, `orca orchestration worker-list <here>`, and per open pull request `gh pr view <url> --json state,mergeable,reviewDecision,comments` |
| *remove a workspace* | check first that nothing in it is uncommitted or unpushed; `orca orchestration worker-release --dispatch <dispatch_id>`, then for each child workspace and last the Story workspace `orca worktree rm <here> --worktree path:<workspace> --delete-branch`. Orca keeps a branch it cannot prove merged, as after a squash merge |

**Why two commands start a Story.** `worker-start --worktree new-top-level` cannot name the branch: it adds the user's branch prefix. `worktree create --branch` gives the real `feat/<story>`. If that name is taken, Orca adds a number without an error, so check that `branch` in the result is `refs/heads/feat/<story>`; if it is not, remove the new workspace and ask the owner.

**`path:` needs the real path**, with symlinks resolved, as `orca repo list --json` prints it.

**A follow-up gets a new Dispatch.** When `send` reopens a finished worker, its receipt names a new `dispatchId`. Write it in the Story Notes; that is the one to message next.

### Only in a bot's chat

| Action | Command |
| --- | --- |
| *open an Item* | `orca bot item add --title "<story>" --description-file <file> --done-means "Every pull request is merged" --status planned`. Put `ps-factory Story`, the Workspace path and the Story Notes path in the description, so you find your way back after a reset |
| *ask the owner* | `orca bot item set <n> --status needs-you --comment "<context>" --ask "<question>?" --option "<choice>" --option "<choice>" --recommended <n>` |
| *a pull request is ready* | `orca bot item link <n> <url>`, then `orca bot item set <n> --status needs-you --comment "<what it does, what to check by hand>" --ask "Review and merge <url>?"` |
| *watch a pull request* | `orca automations watch-pr <owner/repo#n> --bot <your name> --for 72h --prompt "ps-factory: read this pull request and follow 'After the owner acts on a pull request' in your role file"`. It fires once, on the first review, comment, conflict, merge, close, finished CI run or the deadline; while the pull request is open, set it again |
| *close an Item* | `orca bot item done <n>` |

`watch-pr` needs a bot and a GitHub pull request. Without either, use the ordinary-session column of the Orchestrator's table.

## Story Lead

| Action | Command |
| --- | --- |
| *ask* | `orca orchestration ask --question "<question>"`. It returns at once, and the answer wakes you after your turn ends |
| *finish* | the `worker_done` command in your dispatch preamble |
| *status card* | `orca worktree set --worktree active --workspace-status <in-progress\|in-review\|completed>`: when you start, when you ask for review, when all is merged |
| *check a title and body* | write each to a file, then `bash <plugin>/scripts/check-private-terms.sh <title file> && bash <plugin>/scripts/check-private-terms.sh <body file> && gh pr create --base <base> --title "$(cat <title file>)" --body-file <body file>` (to change them, end with `gh pr edit <url>` and the same `--title` / `--body-file`). `<plugin>` is the ps-factory folder that holds this file's `reference/`. Send only the checked files, never `--fill`. Exit `1` names the private terms found; `2` means the check could not run |
| *link a pull request* | `orca reference add <url> --worktree active` |
| *create child workspace* | `orca worktree create <here> --repo path:<main checkout> --name <name> --branch <branch> --base-branch <base> --parent-worktree active --setup run --json`. For a further Repo: `<story>`, `feat/<story>`, `origin/<its Target Branch>`. For a parallel Slice: `<story>--<slice>`, `feat/<story>--<slice>`, `origin/feat/<story>`. Check `branch` in the result |
| *wait for CI* | `gh pr checks <url> --watch --fail-fast`, as a background command, so that it wakes you. `no checks reported` right after a push means CI has not started: look again after a minute. If the Project Policy says the Repo has no CI, its checks are the gate |
| *restack a Slice* | in the later Slice's workspace, after `git fetch origin`: `git rebase --onto <new base> <old head of the earlier Slice>`, then `git push --force-with-lease`. The new base is `origin/feat/<story>` once the earlier Slice is merged (then also `gh pr edit <url> --base feat/<story>`), or the earlier Slice's new head when it changed. `git range-diff` shows whether the Slice's own diff changed; if not, record the rebased head as the last reviewed one |

Push a new branch with `git push -u origin <branch>`.

For a Repo that is not on GitHub, its Project notes name the command that replaces each `gh pr` action.

## Briefs

A brief for an Orca worker starts with these lines:

```text
ps-factory role: <Story Lead or QA>
Invoke the ps-factory:run skill and follow your role file.
Write English everywhere, including your terminal replies.
```

A Story Lead's brief goes on with the Story Notes path, `Worker agent: <claude|codex>`, `Builder slots: <n>`, `Final QA: <yes|no>`, and `Wait for QA and CI yourself; send worker_done only when your role file says so.` (Orca's preamble otherwise tells a worker to finish while CI is pending). The Final QA gets the [fixed brief](../roles/qa.md#the-brief) and nothing else.

## Agent and models

- **Agent.** `Agent` under `## Workers` in the Project Policy. `auto` means the agent you run as (Claude Code → `claude`, Codex → `codex`). Record the result in the Story Notes and keep it for the whole Story; never pass `auto` to Orca. To switch a Story at the owner's request, let its Lead finish what it is doing, then start a new one in the same workspace with a resume brief.
- **Claude models**, unless `## Claude Workers` says otherwise: Story Lead `opus`, or `sonnet` for a Story you expect to stay under about 300 changed lines; Dev and QA `sonnet`; Final QA `sonnet` after an `opus` Lead and `opus` after a `sonnet` Lead. Never start a role on a model above `opus`. Pass the alias, not a version such as `claude-opus-5-6`: Claude Code resolves it to the latest release it knows.
- **Codex models:** pass the role's line in `## Codex Workers` as `--model`, or omit the flag when there is none. The Final QA still needs a model other than the Lead's: use its line, or a `claude` worker; with neither, ask the owner.
- The Story Lead must be able to spawn sub-agents. If its host cannot, it finishes with `Final QA needed`, and the Orchestrator starts every QA round as a worker.
- ps-factory must be installed for the chosen agent on the machine that runs the worker.

## Recovering after a reset

The SessionStart hook handles `compact`, `clear` and `resume` in Claude Code, and in Codex when the hook is enabled and trusted (`/hooks`). It finds the Workspace from the folder you run in, so it says nothing in a bot's chat: there, your open Items name the Workspace and the Story Notes. Without the hook, invoke the factory skill again, say which role you are, and follow *On start* (Orchestrator) or *Resume* (Story Lead) from the Story Notes.
